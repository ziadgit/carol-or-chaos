"""Bootstrap entry: run `python scripts/build_corpus.py` to rebuild data/carols.json."""
import hy  # noqa: F401  (teaches Python to import .hy files)
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent.parent))

from carol.corpus import build

if __name__ == "__main__":
    build()
