import { BLOOD_GROUPS, COMPONENTS, COMPONENT_KEYS } from "../../utils/schema";

const esc = (text) => String(text ?? "").replace(/[&<>"']/g, (c) => ({ "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;" })[c]);
const WHEN = new Intl.DateTimeFormat("en-GB", { day: "2-digit", month: "short", year: "numeric", hour: "2-digit", minute: "2-digit" });

/** The one-page report as a small HTML document (A4, print styles only). */
export function stockReportHtml({ bankName, counts, lowGroups = [], generatedAt = new Date() }) {
  const rowTotal = (g) => COMPONENT_KEYS.reduce((sum, c) => sum + (counts?.[g]?.[c] || 0), 0);
  const colTotal = (c) => BLOOD_GROUPS.reduce((sum, g) => sum + (counts?.[g]?.[c] || 0), 0);
  const grand = BLOOD_GROUPS.reduce((sum, g) => sum + rowTotal(g), 0);

  const rows = BLOOD_GROUPS.map((g) => `
      <tr${lowGroups.includes(g) ? ' class="low"' : ""}>
        <th>${esc(g.replace("-", "−"))}${lowGroups.includes(g) ? ' <span class="tag">Low</span>' : ""}</th>
        ${COMPONENT_KEYS.map((c) => `<td>${counts?.[g]?.[c] || 0}</td>`).join("")}
        <td class="total">${rowTotal(g)}</td>
      </tr>`).join("");

  return `<!DOCTYPE html>
<html lang="en"><head><meta charset="utf-8"><title>Available units – ${esc(bankName)}</title>
<style>
  @page { size: A4; margin: 16mm; }
  body { font-family: Inter, Arial, sans-serif; color: #1f2329; font-size: 12px; margin: 0; }
  header { display: flex; justify-content: space-between; align-items: flex-end; border-bottom: 3px solid #b71c1c; padding-bottom: 8px; margin-bottom: 16px; }
  h1 { font-size: 20px; margin: 0; color: #b71c1c; }
  .sub { color: #6b7280; margin: 2px 0 0; }
  .meta { text-align: right; color: #6b7280; }
  .summary { display: flex; gap: 12px; margin-bottom: 16px; }
  .box { flex: 1; border: 1px solid #e3e6eb; border-radius: 8px; padding: 8px 12px; }
  .box b { display: block; font-size: 18px; color: #1f2329; }
  table { width: 100%; border-collapse: collapse; }
  th, td { border: 1px solid #e3e6eb; padding: 6px 8px; text-align: right; }
  thead th { background: #f6f7f9; font-size: 11px; text-transform: uppercase; letter-spacing: .04em; color: #6b7280; }
  tbody th { text-align: left; }
  thead th:first-child { text-align: left; }
  tr.low th, tr.low td { background: #fff7e6; }
  .tag { font-size: 10px; color: #9a5b00; border: 1px solid #f0c36d; border-radius: 99px; padding: 0 6px; }
  .total { font-weight: 700; }
  tfoot td, tfoot th { font-weight: 700; background: #f6f7f9; }
  footer { margin-top: 18px; color: #9aa1ac; font-size: 10px; }
</style></head>
<body>
  <header>
    <div><h1>Available units report</h1><p class="sub">${esc(bankName)}</p></div>
    <div class="meta">Generated ${esc(WHEN.format(generatedAt))}</div>
  </header>
  <section class="summary">
    <div class="box">Available units<b>${grand}</b></div>
    <div class="box">Low-stock groups<b>${lowGroups.length ? esc(lowGroups.map((g) => g.replace("-", "−")).join(", ")) : "None"}</b></div>
  </section>
  <table>
    <thead><tr><th>Group</th>${COMPONENT_KEYS.map((c) => `<th>${esc(COMPONENTS[c])}</th>`).join("")}<th>Total</th></tr></thead>
    <tbody>${rows}</tbody>
    <tfoot><tr><th>Total</th>${COMPONENT_KEYS.map((c) => `<td>${colTotal(c)}</td>`).join("")}<td>${grand}</td></tr></tfoot>
  </table>
  <footer>Available = screened, not expired, not reserved or issued. Synthetic prototype data (BBDMS).</footer>
</body></html>`;
}

/**
 * Opens the print window for the report: choose "Save as PDF" to download it.
 * Uses a hidden frame, so no pop-up blocker gets in the way and no extra library is needed.
 */
export function printStockReport(data) {
  const frame = document.createElement("iframe");
  frame.setAttribute("aria-hidden", "true");
  frame.style.cssText = "position:fixed;right:0;bottom:0;width:0;height:0;border:0;";
  document.body.appendChild(frame);
  const doc = frame.contentWindow.document;
  doc.open();
  doc.write(stockReportHtml(data));
  doc.close();
  frame.contentWindow.focus();
  frame.contentWindow.print();
  // The print dialog blocks until it is closed; give it a moment, then tidy up
  setTimeout(() => frame.remove(), 1000);
}
