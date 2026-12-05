import hashlib
import json
import math
import re
from typing import List, Dict, Any, Optional
import httpx
from sqlalchemy.ext.asyncio import AsyncSession
from sqlalchemy.future import select

from app.core.config import settings
from app.models.agent import FitnessKnowledgeChunk
from app.rag.corpus import FITNESS_DOCUMENTS
from app.rag.chunker import chunk_corpus


EMBEDDING_DIM = 128

# Synonym expansion helps dense hash embeddings capture domain semantics even offline
SYNONYM_MAP = {
    "hypertrophy": ["muscle", "growth", "size", "mass", "sets", "volume"],
    "muscle": ["hypertrophy", "growth", "fiber", "mass"],
    "protein": ["amino", "mps", "grams", "diet", "chicken", "whey"],
    "fat": ["weight", "loss", "deficit", "cut", "calories", "tdee"],
    "squat": ["quads", "knee", "depth", "lean", "valgus", "glutes"],
    "bench": ["chest", "pec", "shoulder", "elbow", "press", "scapula"],
    "deadlift": ["hinge", "posterior", "lumbar", "back", "hamstring"],
    "plateau": ["stalled", "deload", "recovery", "progress", "fatigue"],
    "water": ["hydration", "fluid", "electrolyte", "dehydration"],
    "rest": ["interval", "recovery", "atp", "minutes", "seconds"],
}


def compute_embedding(text: str, use_gemini: bool = False) -> List[float]:
    """
    Produces a normalized 128-dim semantic vector.
    Uses Gemini embeddings if explicitly enabled & API key is valid; falls back to
    deterministic token + bigram + domain-synonym hashed dense vector so retrieval works everywhere.
    """
    if use_gemini and settings.GEMINI_API_KEY and settings.GEMINI_API_KEY != "dev_dummy_key":
        try:
            import google.generativeai as genai
            genai.configure(api_key=settings.GEMINI_API_KEY)
            res = genai.embed_content(model="models/text-embedding-004", content=text)
            vec = res["embedding"][:EMBEDDING_DIM]
            norm = math.sqrt(sum(v * v for v in vec)) or 1.0
            return [round(v / norm, 6) for v in vec]
        except Exception:
            pass

    vec = [0.0] * EMBEDDING_DIM
    tokens = re.findall(r"[a-z0-9]+", text.lower())
    expanded: List[tuple[str, float]] = []
    for i, tok in enumerate(tokens):
        expanded.append((tok, 1.0))
        if tok in SYNONYM_MAP:
            for syn in SYNONYM_MAP[tok]:
                expanded.append((syn, 0.45))
        if i + 1 < len(tokens):
            expanded.append((f"{tok}_{tokens[i+1]}", 1.3))
        # Character 3-grams for morphological similarity (squat/squatting)
        if len(tok) >= 4:
            for c_i in range(len(tok) - 2):
                expanded.append((tok[c_i : c_i + 3], 0.35))

    for feature, weight in expanded:
        h = int(hashlib.md5(feature.encode("utf-8")).hexdigest(), 16)
        bucket = h % EMBEDDING_DIM
        sign = 1.0 if ((h >> 8) & 1) == 0 else -1.0
        vec[bucket] += sign * weight

    norm = math.sqrt(sum(v * v for v in vec)) or 1.0
    return [round(v / norm, 6) for v in vec]


def cosine_similarity(a: List[float], b: List[float]) -> float:
    if not a or not b:
        return 0.0
    n = min(len(a), len(b))
    return round(sum(a[i] * b[i] for i in range(n)), 4)


async def ensure_knowledge_base_indexed(db: AsyncSession) -> int:
    """Ingests, chunks, embeds, and stores curated fitness documents into SQLite/PostgreSQL (and Qdrant if configured)."""
    res = await db.execute(select(FitnessKnowledgeChunk.id))
    existing_count = len(res.scalars().all())
    chunks = chunk_corpus(FITNESS_DOCUMENTS)
    if existing_count >= len(chunks):
        return existing_count

    if existing_count > 0:
        from sqlalchemy import delete
        await db.execute(delete(FitnessKnowledgeChunk))

    qdrant_points = []
    for idx, ch in enumerate(chunks):
        emb = compute_embedding(f"{ch['title']} {ch['category']} {ch['content']}")
        db.add(FitnessKnowledgeChunk(
            docId=ch["docId"],
            title=ch["title"],
            category=ch["category"],
            source=ch["source"],
            content=ch["content"],
            chunkIndex=ch["chunkIndex"],
            embeddingJson=json.dumps(emb),
        ))
        qdrant_points.append({
            "id": idx + 1,
            "vector": emb,
            "payload": {
                "docId": ch["docId"],
                "title": ch["title"],
                "category": ch["category"],
                "source": ch["source"],
                "content": ch["content"],
            },
        })

    await db.commit()

    # Sync with Qdrant service if QDRANT_URL is configured (Phase 6)
    if settings.QDRANT_URL:
        try:
            async with httpx.AsyncClient(timeout=3.0) as client:
                await client.put(
                    f"{settings.QDRANT_URL.rstrip('/')}/collections/synapse_fitness",
                    json={"vectors": {"size": EMBEDDING_DIM, "distance": "Cosine"}},
                )
                await client.put(
                    f"{settings.QDRANT_URL.rstrip('/')}/collections/synapse_fitness/points",
                    json={"points": qdrant_points},
                )
        except Exception as e:
            print(f"[RAG] Qdrant sync skipped (using local DB vector store): {e}")

    return len(chunks)


async def retrieve_relevant_chunks(
    db: AsyncSession,
    query: str,
    top_k: int = 3,
    category: Optional[str] = None,
) -> List[Dict[str, Any]]:
    await ensure_knowledge_base_indexed(db)
    q_vec = compute_embedding(query)

    # Try Qdrant vector query if configured
    if settings.QDRANT_URL and not category:
        try:
            async with httpx.AsyncClient(timeout=2.5) as client:
                resp = await client.post(
                    f"{settings.QDRANT_URL.rstrip('/')}/collections/synapse_fitness/points/search",
                    json={"vector": q_vec, "limit": top_k, "with_payload": True},
                )
                if resp.status_code == 200:
                    hits = resp.json().get("result", [])
                    if hits:
                        return [
                            {
                                "docId": h["payload"]["docId"],
                                "title": h["payload"]["title"],
                                "category": h["payload"]["category"],
                                "source": h["payload"]["source"],
                                "content": h["payload"]["content"],
                                "score": round(float(h.get("score", 0.0)), 4),
                            }
                            for h in hits
                        ]
        except Exception:
            pass

    stmt = select(FitnessKnowledgeChunk)
    if category:
        stmt = stmt.where(FitnessKnowledgeChunk.category == category)
    res = await db.execute(stmt)
    chunks = res.scalars().all()

    scored = []
    q_tokens = set(re.findall(r"[a-z0-9]+", query.lower()))
    for ch in chunks:
        emb = json.loads(ch.embeddingJson or "[]")
        sim = cosine_similarity(q_vec, emb)
        c_tokens = set(re.findall(r"[a-z0-9]+", f"{ch.title} {ch.content}".lower()))
        lexical_bonus = (len(q_tokens & c_tokens) / max(1, len(q_tokens))) * 0.25
        final_score = round(sim + lexical_bonus, 4)
        scored.append({
            "docId": ch.docId,
            "title": ch.title,
            "category": ch.category,
            "source": ch.source,
            "chunkIndex": ch.chunkIndex,
            "content": ch.content,
            "score": final_score,
        })

    scored.sort(key=lambda x: x["score"], reverse=True)
    return scored[:top_k]


async def answer_fitness_question(
    db: AsyncSession,
    question: str,
    top_k: int = 3,
    category: Optional[str] = None,
) -> Dict[str, Any]:
    retrieved = await retrieve_relevant_chunks(db, question, top_k=top_k, category=category)
    if not retrieved:
        return {
            "answer": "No grounded fitness references matched your query.",
            "references": [],
            "grounded": False,
        }

    # Build grounded answer from retrieved evidence (and polish via Gemini when live)
    context_text = "\n\n".join(
        f"[{i+1}] {r['title']} ({r['source']}): {r['content']}"
        for i, r in enumerate(retrieved)
    )
    answer = (
        f"Based on retrieved sports science guidelines:\n\n"
        f"{retrieved[0]['content']}\n\n"
        + (f"Additional context: {retrieved[1]['content']}" if len(retrieved) > 1 else "")
    ).strip()

    if settings.GEMINI_API_KEY and settings.GEMINI_API_KEY != "dev_dummy_key":
        try:
            import google.generativeai as genai
            genai.configure(api_key=settings.GEMINI_API_KEY)
            model = genai.GenerativeModel("gemini-2.5-flash")
            prompt = (
                "Answer the user's fitness question strictly using ONLY the provided reference chunks. "
                "Cite source numbers like [1], [2]. Do not invent facts outside the context.\n\n"
                f"Context:\n{context_text}\n\nQuestion: {question}"
            )
            res = model.generate_content(prompt)
            if res.text and res.text.strip():
                answer = res.text.strip()
        except Exception:
            pass

    references = [
        {
            "docId": r["docId"],
            "title": r["title"],
            "category": r["category"],
            "source": r["source"],
            "score": r["score"],
            "excerpt": r["content"][:160] + ("..." if len(r["content"]) > 160 else ""),
        }
        for r in retrieved
    ]

    return {
        "question": question,
        "answer": answer,
        "references": references,
        "grounded": True,
    }


async def evaluate_rag_pipeline(db: AsyncSession) -> Dict[str, Any]:
    """Phase 6 RAG Evaluation on curated benchmark queries (Hit Rate, MRR, Term Groundedness)."""
    eval_cases = [
        {
            "query": "How many weekly sets should I do for muscle hypertrophy?",
            "expectedDoc": "hypertrophy_volume_01",
            "expectedTerms": ["10", "20", "mechanical tension"],
        },
        {
            "query": "How much daily protein per kg for muscle growth?",
            "expectedDoc": "protein_nutrition_05",
            "expectedTerms": ["1.6", "2.2", "protein"],
        },
        {
            "query": "How long should I rest between heavy strength squat sets?",
            "expectedDoc": "strength_periodization_02",
            "expectedTerms": ["2 to 5 minutes", "strength"],
        },
        {
            "query": "How do I fix forward lean and knee valgus in squats?",
            "expectedDoc": "squat_biomechanics_03",
            "expectedTerms": ["forward", "knee", "ankle"],
        },
        {
            "query": "How should I overcome a training plateau?",
            "expectedDoc": "hydration_recovery_07",
            "expectedTerms": ["plateau", "deload"],
        },
    ]

    hits = 0
    mrr_sum = 0.0
    groundedness_scores = []
    details = []

    for case in eval_cases:
        res = await answer_fitness_question(db, case["query"], top_k=3)
        doc_ids = [ref["docId"] for ref in res["references"]]
        hit = case["expectedDoc"] in doc_ids
        rank = (doc_ids.index(case["expectedDoc"]) + 1) if hit else 0
        if hit:
            hits += 1
            mrr_sum += 1.0 / rank
        ans_lower = res["answer"].lower()
        term_matches = sum(1 for t in case["expectedTerms"] if t.lower() in ans_lower)
        g_score = round(term_matches / len(case["expectedTerms"]), 2)
        groundedness_scores.append(g_score)
        details.append({
            "query": case["query"],
            "expectedDoc": case["expectedDoc"],
            "retrievedDocs": doc_ids,
            "hit": hit,
            "rank": rank,
            "groundednessScore": g_score,
        })

    n = len(eval_cases)
    return {
        "totalCases": n,
        "hitRateAt3": round(hits / n, 3),
        "mrr": round(mrr_sum / n, 3),
        "avgGroundedness": round(sum(groundedness_scores) / n, 3),
        "details": details,
    }
