// Survives a second render, not a reload.
const loadedAt = String(Math.random());

window.basalt = {
  render(payload) {
    document.documentElement.dataset.loadedAt = loadedAt;
    document.getElementById("title").textContent = payload.title;
    document.getElementById("rows").replaceChildren(
      ...payload.rows.map((row) => Object.assign(document.createElement("li"), { textContent: row })),
    );
  },
};

document.addEventListener("securitypolicyviolation", (event) => {
  document.getElementById("net").textContent = "refused by " + event.effectiveDirective;
});
// The page's own stylesheet: it would answer if the policy let the page fetch.
fetch("page.css").then(
  () => { document.getElementById("net").textContent = "fetched"; },
  () => {},
);
