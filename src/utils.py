"""Common text normalization, identifier quoting and string manipulation utilities."""
import re
import unicodedata


def quote(x: str) -> str:
    """Safely quote a SQL identifier with double quotes."""
    return '"' + str(x).replace('"', '""') + '"'


def norm(x: str) -> str:
    """Normalize text: NFKD decomposition, replace Vietnamese đ/Đ, drop accents, keep alphanumeric and underscores."""
    x = unicodedata.normalize("NFKD", str(x).replace("đ", "d").replace("Đ", "D"))
    return re.sub(r"[^a-z0-9]+", "_", x.encode("ascii", "ignore").decode().lower()).strip("_")


def ckey(x: str) -> str:
    """Column-name key: like norm, but camelCase headers (MaHoaDon) are split into words."""
    return norm(re.sub(r"(?<=[a-z0-9])(?=[A-Z])", "_", str(x)))
