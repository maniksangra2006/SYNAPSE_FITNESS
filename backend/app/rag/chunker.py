from typing import List, Dict, Any


def chunk_document(
    doc: Dict[str, Any],
    chunk_size_words: int = 75,
    overlap_words: int = 20,
) -> List[Dict[str, Any]]:
    words = doc["content"].split()
    if len(words) <= chunk_size_words:
        return [
            {
                "docId": doc["docId"],
                "title": doc["title"],
                "category": doc["category"],
                "source": doc["source"],
                "chunkIndex": 0,
                "content": doc["content"],
            }
        ]

    chunks: List[Dict[str, Any]] = []
    step = max(1, chunk_size_words - overlap_words)
    idx = 0
    chunk_i = 0
    while idx < len(words):
        window = words[idx : idx + chunk_size_words]
        chunks.append({
            "docId": doc["docId"],
            "title": doc["title"],
            "category": doc["category"],
            "source": doc["source"],
            "chunkIndex": chunk_i,
            "content": " ".join(window),
        })
        if idx + chunk_size_words >= len(words):
            break
        idx += step
        chunk_i += 1
    return chunks


def chunk_corpus(documents: List[Dict[str, Any]]) -> List[Dict[str, Any]]:
    all_chunks: List[Dict[str, Any]] = []
    for doc in documents:
        all_chunks.extend(chunk_document(doc))
    return all_chunks
