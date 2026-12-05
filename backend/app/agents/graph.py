import inspect
import time
from typing import Callable, Dict, Any, Optional, List

START = "__start__"
END = "__end__"


class CompiledGraph:
    """Executes nodes and conditional transitions cleanly with optional span tracing."""

    def __init__(
        self,
        nodes: Dict[str, Callable],
        edges: Dict[str, str],
        conditional_edges: Dict[str, tuple],
        entry_point: str,
    ):
        self.nodes = nodes
        self.edges = edges
        self.conditional_edges = conditional_edges
        self.entry_point = entry_point

    async def ainvoke(self, initial_state: Dict[str, Any], trace_ctx: Any = None) -> Dict[str, Any]:
        state = dict(initial_state)
        state.setdefault("execution_trace", [])
        current = self.entry_point
        steps = 0
        max_steps = 25

        while current != END and steps < max_steps:
            steps += 1
            fn = self.nodes[current]
            t0 = time.perf_counter()
            if inspect.iscoroutinefunction(fn):
                updates = await fn(state)
            else:
                updates = fn(state)
            elapsed_ms = (time.perf_counter() - t0) * 1000

            if isinstance(updates, dict):
                state.update(updates)
            state["execution_trace"].append({
                "node": current,
                "durationMs": round(elapsed_ms, 2),
            })
            if trace_ctx is not None:
                trace_ctx.add_span(name=f"node:{current}", duration_ms=elapsed_ms)

            if current in self.conditional_edges:
                router_fn, path_map = self.conditional_edges[current]
                route_key = await router_fn(state) if inspect.iscoroutinefunction(router_fn) else router_fn(state)
                current = path_map.get(route_key, END)
            elif current in self.edges:
                current = self.edges[current]
            else:
                current = END

        return state


class StateGraph:
    """LangGraph-compatible state graph orchestration engine."""

    def __init__(self, state_schema: Any = dict):
        self.state_schema = state_schema
        self.nodes: Dict[str, Callable] = {}
        self.edges: Dict[str, str] = {}
        self.conditional_edges: Dict[str, tuple] = {}
        self.entry_point: Optional[str] = None

    def add_node(self, name: str, fn: Callable) -> "StateGraph":
        self.nodes[name] = fn
        return self

    def set_entry_point(self, name: str) -> "StateGraph":
        self.entry_point = name
        return self

    def add_edge(self, source: str, target: str) -> "StateGraph":
        if source == START:
            self.entry_point = target
        else:
            self.edges[source] = target
        return self

    def add_conditional_edges(
        self,
        source: str,
        condition: Callable,
        path_map: Dict[str, str],
    ) -> "StateGraph":
        self.conditional_edges[source] = (condition, path_map)
        return self

    def compile(self) -> CompiledGraph:
        if not self.entry_point or self.entry_point not in self.nodes:
            raise ValueError("Graph must define a valid entry point")
        return CompiledGraph(
            nodes=self.nodes,
            edges=self.edges,
            conditional_edges=self.conditional_edges,
            entry_point=self.entry_point,
        )
