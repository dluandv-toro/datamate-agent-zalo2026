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


def thought_snippet(text: str, limit: int = 8000) -> str:
    """Strip <think> wrapper and cap oversized reasoning text to head + tail."""
    raw = text.removeprefix("<think>").lstrip("\n")
    if len(raw) <= limit:
        return raw
    head = limit * 3 // 8
    tail = limit - head
    return raw[:head] + "\n...\n" + raw[-tail:]


def force_close_unclosed(
    base_chats: dict,
    texts: dict,
    complete_fn,
    instruction: str,
) -> None:
    """Finish drafts whose <think> block hit max_tokens using a non-prefill follow-up turn."""
    unclosed = [
        (b, j)
        for b in base_chats
        for j in range(len(texts[b]))
        if "</think>" not in texts[b][j]
    ]
    if not unclosed:
        return
    fchats = [
        base_chats[b]
        + [
            {"role": "assistant", "content": "(analysis notes recorded)"},
            {
                "role": "user",
                "content": f"{instruction}:\n{thought_snippet(texts[b][j])}",
            },
        ]
        for b, j in unclosed
    ]
    fouts = complete_fn(fchats)
    for (b, j), fo in zip(unclosed, fouts):
        raw = texts[b][j].removeprefix("<think>").lstrip("\n")
        texts[b][j] = f"<think>\n{raw}\n</think>\n{fo.outputs[0].text}"
