document.addEventListener("DOMContentLoaded", () => {
  const form = document.querySelector("[data-checklist-quote]")
  const quote = document.getElementById("cobranca")
  if (!form || !quote) return

  const cityCode = form.querySelector("[data-city-code]")
  const cityQuery = form.querySelector("[data-city-query]")
  const cityResults = document.getElementById("city-results")
  const customIss = form.querySelector("[data-custom-iss]")
  const customButton = form.querySelector("[data-city-custom]")
  let timer = null
  let searchTimer = null
  let searchRequest = null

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
    if (!customIss || !cityCode) return
    customIss.hidden = cityCode.dataset.needsRate !== "true"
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

  const chooseCity = (city) => {
    cityCode.value = city.code
    cityCode.dataset.needsRate = city.needs_rate ? "true" : "false"
    cityQuery.value = city.label
    cityQuery.dataset.chosenLabel = city.label
    cityResults.hidden = true
    cityQuery.setAttribute("aria-expanded", "false")
    toggleCustomIss()
    schedule()
  }

  const renderCities = (cities) => {
    cityResults.replaceChildren()
    if (!cities.length) {
      const item = add(cityResults, "li")
      add(item, "p", "Nenhuma cidade com esse nome. Use “Não acho minha cidade” e informe a alíquota.", "hint")
    } else {
      cities.forEach((city) => {
        const item = add(cityResults, "li")
        const button = add(item, "button", city.label)
        button.type = "button"
        button.setAttribute("role", "option")
        button.dataset.cityOption = city.code
        const detail = city.needs_rate ? "Sem alíquota publicada. Você informa entre 2% e 5%." : `Alíquota publicada: ${city.iss_percent}%`
        add(button, "small", detail)
        button.addEventListener("click", () => chooseCity(city))
      })
    }
    cityResults.hidden = false
    cityQuery.setAttribute("aria-expanded", "true")
  }

  const searchCities = () => {
    const term = cityQuery.value.trim()
    if (term.length < 2) {
      cityResults.hidden = true
      cityQuery.setAttribute("aria-expanded", "false")
      return
    }

    if (searchRequest) searchRequest.abort()
    searchRequest = new AbortController()
    const url = new URL(cityQuery.dataset.searchUrl, window.location.origin)
    url.searchParams.set("q", term)
    fetch(url, { headers: { Accept: "application/json" }, signal: searchRequest.signal })
      .then((response) => response.ok ? response.json() : [])
      .then((cities) => renderCities(cities))
      .catch((error) => {
        if (error.name !== "AbortError") cityResults.hidden = true
      })
  }

  cityQuery?.addEventListener("input", () => {
    if (cityQuery.value !== cityQuery.dataset.chosenLabel) {
      cityCode.value = ""
      cityCode.dataset.needsRate = "false"
      toggleCustomIss()
      schedule()
    }
    window.clearTimeout(searchTimer)
    searchTimer = window.setTimeout(searchCities, 180)
  })

  customButton?.addEventListener("click", () => {
    chooseCity({ code: "outro", label: "Outro município", needs_rate: true })
  })

  document.addEventListener("click", (event) => {
    if (!cityResults || cityResults.hidden) return
    if (event.target === cityQuery || cityResults.contains(event.target)) return
    cityResults.hidden = true
    cityQuery.setAttribute("aria-expanded", "false")
  })

  form.addEventListener("input", (event) => {
    if (event.target === cityQuery) return
    schedule()
  })
  form.addEventListener("change", () => {
    toggleCustomIss()
    schedule()
  })

  toggleCustomIss()
  if (cityQuery && cityCode?.value) cityQuery.dataset.chosenLabel = cityQuery.value
  if (form.querySelector("[name='checklist[amount]']")?.value) refresh()
})
