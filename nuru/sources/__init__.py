"""Source adapters. Each yields dicts with a common schema:

    id, audio (bytes or path), text, speaker, gender, language, source, licence, commercial
"""
from .waxal import iter_waxal_tts  # noqa: F401
from .local import iter_local  # noqa: F401
from .common_voice import iter_common_voice  # noqa: F401
from .omnilingual import iter_omnilingual  # noqa: F401
from .fleurs import iter_fleurs  # noqa: F401
from .openslr import iter_openslr, iter_openslr_indexed  # noqa: F401
from .hf_speech import iter_hf_speech  # noqa: F401
