"""
ADK workflow helpers — ParallelAgent / SequentialAgent when SDK >= 2, else asyncio.
"""

from __future__ import annotations

import asyncio
import logging
from typing import Any, Awaitable, Callable, TypeVar

logger = logging.getLogger("agents.core.adk_workflow")

T = TypeVar("T")

HAS_ADK_WORKFLOW = False
ADK_WORKFLOW_SDK_VERSION: str | None = None

try:
    from google.adk.agents import ParallelAgent, SequentialAgent  # type: ignore

    HAS_ADK_WORKFLOW = True
    ADK_WORKFLOW_SDK_VERSION = "google.adk"
except ImportError:
    ParallelAgent = None  # type: ignore
    SequentialAgent = None  # type: ignore


def workflow_metadata(label: str, pattern: str, count: int) -> dict[str, Any]:
    return {
        "adk_workflow": True,
        "adk_sdk_installed": HAS_ADK_WORKFLOW,
        "pattern": pattern,
        "label": label,
        "sub_agent_count": count,
    }


def _instantiate_workflow_agent(pattern: str, label: str, count: int) -> Any | None:
    """Best-effort ADK 2 workflow agent shell for showcase metadata (no sub-agent graph yet)."""
    if not HAS_ADK_WORKFLOW:
        return None
    try:
        if pattern == "parallel" and ParallelAgent is not None:
            return ParallelAgent(name=label)  # type: ignore[misc]
        if pattern == "sequential" and SequentialAgent is not None:
            return SequentialAgent(name=label)  # type: ignore[misc]
    except Exception as exc:
        logger.debug("ADK workflow agent shell not constructed: %s", exc)
    return None


async def run_parallel(
    label: str,
    tasks: list[tuple[str, Callable[[], Awaitable[T]]]],
) -> list[T | BaseException]:
    """
    Run named async tasks in parallel. Instantiates ADK ParallelAgent when the SDK allows;
    execution uses asyncio.gather for Cloud Run compatibility.
    """
    if not tasks:
        return []

    agent = _instantiate_workflow_agent("parallel", label, len(tasks))
    if agent is not None:
        logger.info(
            "ADK workflow: ParallelAgent [%s] (%d sub-agents), shell=%s",
            label,
            len(tasks),
            type(agent).__name__,
        )
    elif HAS_ADK_WORKFLOW:
        logger.info("ADK workflow: ParallelAgent pattern [%s] (%d tasks)", label, len(tasks))

    coros = [fn() for _, fn in tasks]
    return await asyncio.gather(*coros, return_exceptions=True)


async def run_sequential(
    label: str,
    steps: list[tuple[str, Callable[[], Awaitable[Any]]]],
) -> list[Any]:
    """Run steps in order (SequentialAgent pattern)."""
    agent = _instantiate_workflow_agent("sequential", label, len(steps))
    if agent is not None:
        logger.info(
            "ADK workflow: SequentialAgent [%s] (%d steps), shell=%s",
            label,
            len(steps),
            type(agent).__name__,
        )
    elif HAS_ADK_WORKFLOW:
        logger.info("ADK workflow: SequentialAgent pattern [%s] (%d steps)", label, len(steps))

    results: list[Any] = []
    for name, fn in steps:
        try:
            results.append(await fn())
        except Exception as exc:
            logger.error("Sequential step %s failed: %s", name, exc)
            raise
    return results
