"""Where the translation rules and the spelling of every name live: the Vraki Atlas.

Deovandski, 2026-12-31: "transfer all the glossary and translation rules to the
atlas as well [...] That way all #HusbandOutWorld projects follows the same
rules." This repository keeps the translations themselves (i18n/<lang>/ and
game/i18n/<lang>.po) and no copy of the rules or the glossaries. The work files
of tools/i18n.py and tools/game_i18n.py send whoever translates there.
"""
PAGE = "https://atlas.husbandoutworld.com/translations/"
RAW = "https://raw.githubusercontent.com/Deovandski/vraki-atlas/main/translations/"
RULES = RAW + "rules.json"
README = RAW + "README.md"


def glossary(lang: str) -> str:
    return f"{RAW}glossary/{lang}.json"


def for_work_file(lang: str) -> dict:
    """The lines a work file opens with: what to read before translating."""
    return {
        "atlas_rules": RULES,
        "glossary": glossary(lang),
        "names": "Read both files first. Look a name up in the glossary's names, landmarks and terms, then in its "
                 "projects' sinoi and websites lists; the brackets at the end of an entry are never shown. A name that "
                 "isn't there stays as in English where rules.json gives the language's names as latin; in the others "
                 "it's missing, and is added in the Atlas (" + README + "), never here.",
    }
