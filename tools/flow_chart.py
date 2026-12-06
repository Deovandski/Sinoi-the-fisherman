"""FlowChart: a flowchart as plain HTML (issue #314), styled by site/flow-chart.css.

Ported from Deovandski/Deovandski src/components/reusable/FlowChart.astro (#401 there): no chart library, so
the text is ordinary page text that the translation step (tools/i18n.py), search engines and screen readers
all read, and it flips for right-to-left languages by itself. Steps are an ordered list; a step can split
into branches (each a labelled column with its own steps).

    from flow_chart import render
    html = render({
        "title": "What happens on a push to main",
        "across": True,                      # a row of steps on a wide screen (keep it to 6 or fewer)
        "steps": [
            {"kind": "start", "icon": "⬆️", "title": "git push", "text": "to main"},
            {"title": "Run the tests", "code": "tests/test_*.gd"},
            {"kind": "decision", "title": "All green?", "branches": [
                {"label": "Yes", "steps": [{"kind": "end", "title": "Deployed"}]},
                {"label": "No", "steps": [{"kind": "warn", "title": "Nothing changes"}]},
            ]},
            {"kind": "store", "title": "stats.json"},
        ],
        "caption": "A small line under the chart.",
    })

A step: title (required), text, icon, code, kind ("step" a box, "start" / "end" a pill, "decision" a
six-sided box, "store" a file or database drawn as a drum, "warn" dashed and warm), branches
[{label, steps}]. "words" overrides what screen readers hear before a decision or a store.
"""
import html

WORDS = {"decision": "Choice:", "store": "Saved to:"}


def _e(text: str) -> str:
    return html.escape(str(text), quote=False)


def _chain(steps: list, words: dict, depth: int) -> list:
    pad = "  " * depth
    out = [f'{pad}<ol class="fc__chain">']
    for i, s in enumerate(steps):
        kind = s.get("kind", "step")
        shape = "start" if kind == "end" else kind
        out.append(f'{pad}  <li class="fc__item fc__item--{kind}">')
        if i > 0:
            out.append(f'{pad}    <span class="fc__arrow" aria-hidden="true"></span>')
        cls = f"fc__node fc__node--{shape}"
        inner = []
        if kind in ("decision", "store"):
            inner.append(f'<span class="fc__sr">{_e(words[kind])} </span>')
        if s.get("icon"):
            inner.append(f'<span class="fc__icon" aria-hidden="true">{_e(s["icon"])}</span>')
        inner.append(f'<b class="fc__t">{_e(s["title"])}</b>')
        if s.get("text"):
            inner.append(f'<span class="fc__x">{_e(s["text"])}</span>')
        if s.get("code"):
            inner.append(f'<code class="fc__c" translate="no">{_e(s["code"])}</code>')
        out.append(f'{pad}    <div class="{cls}">{"".join(inner)}</div>')
        if s.get("branches"):
            out.append(f'{pad}    <ul class="fc__branches" style="--fc-n: {len(s["branches"])}">')
            for b in s["branches"]:
                out.append(f'{pad}      <li class="fc__branch">')
                out.append(f'{pad}        <span class="fc__arrow" aria-hidden="true"></span>')
                out.append(f'{pad}        <span class="fc__label">{_e(b["label"])}</span>')
                out += _chain(b["steps"], words, depth + 4)
                out.append(f'{pad}      </li>')
            out.append(f'{pad}    </ul>')
        out.append(f'{pad}  </li>')
    out.append(f'{pad}</ol>')
    return out


def render(chart: dict) -> str:
    """A whole chart: <figure class="fc"> with its caption, the steps, and an optional line under it."""
    words = {**WORDS, **chart.get("words", {})}
    across = ' data-across=""' if chart.get("across") else ""
    out = [f'<figure class="fc"{across}>']
    if chart.get("title"):
        out.append(f'  <figcaption class="fc__title">{_e(chart["title"])}</figcaption>')
    out.append('  <div class="fc__box">')
    out += _chain(chart["steps"], words, 2)
    out.append("  </div>")
    if chart.get("caption"):
        out.append(f'  <p class="fc__caption">{_e(chart["caption"])}</p>')
    out.append("</figure>")
    return "\n".join(out)
