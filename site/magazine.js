// Tight Lines, the magazine guide (issue #1167). On a wide screen, on paper and in the PDF each page is one sheet
// (.mg-sheets), and the text of each is sized to fill it whatever the language: --fit, found by trying. A phone keeps
// one flowing column. Without JavaScript every screen gets that column.
(function () {
  const root = document.documentElement
  const wide = matchMedia('(min-width: 760px)')
  const LEAST = 0.55, MOST = 1.35

  function over(body) {
    // Too long shows as a third column on a page of text, and as height on a page of cards (whose tilted postcards
    // reach a little past the sides on purpose).
    const cards = body.classList.contains('mg-body--wide')
    return body.scrollHeight > body.clientHeight + 1 || (!cards && body.scrollWidth > body.clientWidth + 1)
  }

  function fitPage(page) {
    const body = page.querySelector('.mg-body')
    if (!body) return true
    let low = LEAST, high = MOST
    for (let i = 0; i < 9; i++) {
      const mid = (low + high) / 2
      page.style.setProperty('--fit', mid)
      if (over(body)) high = mid
      else low = mid
    }
    page.style.setProperty('--fit', (low * 0.99).toFixed(4))   // a hair less, for the printer's rounding
    return !over(body)
  }

  // Lays the pages out as sheets (or as a column) and returns the ids of the pages whose text doesn't fit.
  function layOut(sheets) {
    root.classList.toggle('mg-sheets', sheets)
    const pages = [...document.querySelectorAll('.mg-page')]
    if (!sheets) {
      for (const p of pages) p.style.removeProperty('--fit')
      return []
    }
    return pages.filter(p => !fitPage(p)).map(p => p.id)
  }

  window.magazineLayOut = layOut   // tools/magazine_pdf.py
  const go = () => layOut(wide.matches)
  go()
  document.fonts.ready.then(go)
  wide.addEventListener('change', go)
  addEventListener('beforeprint', () => layOut(true))
  addEventListener('afterprint', go)
})()
