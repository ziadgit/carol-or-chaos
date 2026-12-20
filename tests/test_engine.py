"""Tests for the Hy markov engine. Bootstrap Hy, then treat carol.engine as Python."""
import hy  # noqa: F401

import json
import random
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

from carol import engine  # noqa: E402


def sample_data(tmp_path):
    verses = [
        {"text": ["hark the herald angels sing", "glory to the newborn king", "peace on earth and mercy mild"], "title": "HARK", "book": "test"},
        {"text": ["god rest ye merry gentlemen", "let nothing you dismay", "for jesus christ our saviour"], "title": "GOD REST", "book": "test"},
        {"text": ["deck the halls with boughs of holly", "fa la la la la", "tis the season to be jolly"], "title": "DECK", "book": "test"},
    ]
    return {"verses": verses, "meta": {"count": 3}}


def test_chain_records_transitions():
    lines = [["a", "b", "c"], ["a", "b", "d"]]
    chain, beginnings = engine.build_chain(lines)
    assert sorted(chain[("a", "b")]) == ["c", "d"]
    assert beginnings == [["a", "b"], ["a", "b"]]


def test_generate_fake_verse_shape_and_originality():
    data = sample_data(None)
    lines = engine.verse_lines(data)
    chain, beginnings = engine.build_chain(lines)
    rng = random.Random(42)
    verse = engine.generate_fake_verse(chain, beginnings, engine.corpus_line_fingerprints(data["verses"]), rng)
    assert len(verse) == engine.LINES_PER_VERSE
    assert all(len(l.split()) >= 2 for l in verse)
    corpus_normalized = {engine.normalize(line) for v in data["verses"] for line in v["text"]}
    for l in verse:
        assert engine.normalize(l) not in corpus_normalized, f"plagiarized: {l}"


def test_make_round_real_and_fake_paths():
    data = sample_data(None)
    chain, beginnings = engine.build_chain(engine.verse_lines(data))
    rng = random.Random(1)
    seen_real = seen_fake = False
    for _ in range(50):
        rnd = engine.make_round(data, chain, beginnings, rng)
        assert set(rnd) == {"lines", "real", "title", "book"}
        assert 3 <= len(rnd["lines"]) <= 10
        seen_real |= rnd["real"]
        seen_fake |= not rnd["real"]
        if rnd["real"]:
            assert rnd["title"], "real rounds carry the carol title"
        else:
            assert rnd["title"] == ""
    assert seen_real and seen_fake


def test_real_rounds_are_verbatim_corpus():
    data = sample_data(None)
    chain, beginnings = engine.build_chain(engine.verse_lines(data))
    rng = random.Random(3)
    corpus_texts = {tuple(v["text"]) for v in data["verses"]}
    hits = 0
    for _ in range(50):
        rnd = engine.make_round(data, chain, beginnings, rng)
        if rnd["real"]:
            assert tuple(rnd["lines"]) in corpus_texts
            hits += 1
    assert hits > 5


def test_stats_shape():
    data = sample_data(None)
    chain, _ = engine.build_chain(engine.verse_lines(data))
    s = engine.stats(data, chain)
    assert s["verses"] == 3
    assert s["chain_nodes"] > 0 and s["chain_edges"] >= s["chain_nodes"]


def test_real_corpus_builds_and_rounds_flow():
    path = Path(__file__).resolve().parent.parent / "data" / "carols.json"
    data = engine.load_data(path)
    assert len(data["verses"]) >= 50, "corpus suspiciously small"
    chain, beginnings = engine.build_chain(engine.verse_lines(data))
    rng = random.Random(9)
    rnd = engine.make_round(data, chain, beginnings, rng)
    assert rnd["lines"]
