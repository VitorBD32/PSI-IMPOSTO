document.addEventListener("click", (event) => {
  const button = event.target.closest("[data-toggle-password]")
  if (!button) return

  const input = document.getElementById(button.getAttribute("data-toggle-password"))
  if (!input) return

  const showing = input.type === "password"
  input.type = showing ? "text" : "password"
  button.setAttribute("aria-pressed", showing ? "true" : "false")
  button.textContent = showing ? "Ocultar" : "Mostrar"
  input.focus()
})
