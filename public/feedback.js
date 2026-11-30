document.addEventListener("click", (event) => {
  const opener = event.target.closest("[data-open-dialog]")
  if (!opener) return

  const dialog = document.getElementById(opener.getAttribute("data-open-dialog"))
  if (dialog && typeof dialog.showModal === "function") dialog.showModal()
})
