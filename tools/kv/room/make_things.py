"""The dark corners of the things' maker, under a name that isn't ours too."""
import importlib.util
import os

_spec = importlib.util.spec_from_file_location("kv_things_make", os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "things", "make.py"))
_make = importlib.util.module_from_spec(_spec)
_spec.loader.exec_module(_make)
corners_dark = _make.corners_dark
