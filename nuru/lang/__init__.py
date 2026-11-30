"""Language core: one description of every language, shared by all Nuru engines."""
from .registry import Language, get, all_languages, resolve, by_code
from .orthography import nfc, clusters, fold, fold_char, strip_marks, split_marks, is_mark

__all__ = ["Language", "get", "all_languages", "resolve", "by_code",
           "nfc", "clusters", "fold", "fold_char", "strip_marks", "split_marks", "is_mark"]
