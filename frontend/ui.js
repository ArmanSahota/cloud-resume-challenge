// UI-only enhancements. The WebSocket client remains unchanged.
const reducedMotion = window.matchMedia("(prefers-reduced-motion: reduce)");

if ("IntersectionObserver" in window && !reducedMotion.matches) {
  const reveal = new IntersectionObserver((entries, observer) => {
    for (const entry of entries) {
      if (entry.isIntersecting) {
        entry.target.classList.add("is-visible");
        observer.unobserve(entry.target);
      }
    }
  }, { threshold: 0.12 });

  document.querySelectorAll(".reveal").forEach((element) => reveal.observe(element));
}

// Indicate live connectivity based only on the real status reported by script.js.
const statusElement = document.getElementById("connection-status");
const telemetry = document.querySelector(".connection");
const syncStatus = () => {
  telemetry.classList.toggle("is-live", statusElement.textContent.trim() === "Live connection");
};
syncStatus();
new MutationObserver(syncStatus).observe(statusElement, { childList: true, characterData: true, subtree: true });

// Briefly emphasize real numeric updates; never invent or modify the count.
for (const id of ["visitor-count", "active-count"]) {
  const readout = document.getElementById(id);
  let last = readout.textContent;
  new MutationObserver(() => {
    const current = readout.textContent;
    if (current === last) return;
    last = current;
    if (current === "—" || reducedMotion.matches) return;
    readout.classList.remove("metric-updated");
    void readout.offsetWidth;
    readout.classList.add("metric-updated");
  }).observe(readout, { childList: true, characterData: true, subtree: true });
}

// Keep navigation location aligned with the visible section.
const links = [...document.querySelectorAll(".nav-links a")];
let pending = false;
function markSection() {
  const headerBottom = document.querySelector(".site-header").getBoundingClientRect().bottom;
  let selected = null;
  for (const link of links) {
    const section = document.querySelector(link.hash);
    if (section && section.getBoundingClientRect().top <= headerBottom + 90) selected = link;
  }
  for (const link of links) {
    if (link === selected) link.setAttribute("aria-current", "location");
    else link.removeAttribute("aria-current");
  }
  pending = false;
}
window.addEventListener("scroll", () => {
  if (!pending) {
    pending = true;
    requestAnimationFrame(markSection);
  }
}, { passive: true });
window.addEventListener("resize", markSection, { passive: true });
markSection();
