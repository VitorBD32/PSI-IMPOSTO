document.addEventListener("DOMContentLoaded", () => {
  const form = document.querySelector("[data-checklist-quote]")
  const quote = document.getElementById("cobranca")
  if (!form || !quote) return

  const placeSelect = form.querySelector("[data-place-select]")
  const customIss = form.querySelector("[data-custom-iss]")
  let timer = null

  const brl = (value) => new Intl.NumberFormat("pt-BR", {
    style: "currency",
    currency: "BRL"
  }).format(Number(value))

  const add = (parent, tag, text, className) => {
    const node = document.createElement(tag)
    if (className) node.className = className
    if (text) node.textContent = text
    parent.append(node)
    return node
  }

  const render = (data) => {
    quote.replaceChildren()
    add(quote, "p", "Cobrança com os itens marcados", "eyebrow")
    add(quote, "h2", "Paciente pagaria").id = "cobranca-titulo"

    if (!data.ok) {
      add(quote, "p", data.message || "Informe o preço da sessão para ver a cobrança.")
      return
    }

    add(quote, "p", brl(data.patient_pays), "figure")
    const sessions = Number(data.quantity) === 1 ? "sessão" : "sessões"
    add(quote, "p", `${data.quantity} ${sessions}. Dá ${brl(data.per_session)} por sessão, com ${brl(data.added_total)} de tributos por fora.`)
    add(quote, "p", `Você fica com o preço combinado, ${brl(data.keeps)}.`)

    if (data.place_name) add(quote, "p", `${data.place_name}. ${data.legal_basis || ""}`, "hint")

    const list = add(quote, "ul", null, "quote-lines")
    data.lines.forEach((item) => {
      const row = add(list, "li", null, item.included ? "is-on" : "is-off")
      const label = add(row, "span", item.label)
      const detail = [ item.detail, item.note ].filter(Boolean).join(" · ")
      add(label, "small", detail)
      add(row, "strong", item.included ? brl(item.amount) : "—")
    })

    ;(data.notes || []).forEach((note) => add(quote, "p", note, "hint"))
  }

  const toggleCustomIss = () => {
    if (!customIss || !placeSelect) return
    customIss.hidden = placeSelect.value !== "outro"
  }

  const refresh = () => {
    const params = new URLSearchParams(new FormData(form))
    fetch(`${form.dataset.previewUrl}?${params}`, {
      headers: { Accept: "application/json" }
    }).then((response) => {
      if (!response.ok) return null
      return response.json()
    }).then((data) => {
      if (data) render(data)
    }).catch(() => {})
  }

  const schedule = () => {
    window.clearTimeout(timer)
    timer = window.setTimeout(refresh, 180)
  }

  form.addEventListener("input", schedule)
  form.addEventListener("change", () => {
    toggleCustomIss()
    schedule()
  })

  toggleCustomIss()
  if (form.querySelector("[name='checklist[amount]']")?.value) refresh()
})
