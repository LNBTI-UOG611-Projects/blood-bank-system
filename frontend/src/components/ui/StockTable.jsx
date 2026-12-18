import BloodGroupChip from "./BloodGroupChip";
import { BLOOD_GROUPS, COMPONENTS, COMPONENT_KEYS } from "../../utils/schema";
import "./ui.css";

/**
 * Available units per blood group × component (the API's stock.counts).
 *   <StockTable counts={stock.counts} lowGroups={["O-"]} />
 * Darker cells = more units. Hospital requesters may see this table too: it has counts only (PRD §7.2).
 */
export default function StockTable({ counts, lowGroups = [], caption = "Available units by blood group and component" }) {
  const max = Math.max(1, ...BLOOD_GROUPS.flatMap((g) => COMPONENT_KEYS.map((c) => counts?.[g]?.[c] || 0)));
  const level = (n) => (n === 0 ? 0 : Math.min(4, Math.ceil((n / max) * 4)));

  return (
    <div className="table-wrap">
      <table className="data-table stock-table">
        <caption className="visually-hidden">{caption}</caption>
        <thead>
          <tr>
            <th scope="col">Group</th>
            {COMPONENT_KEYS.map((c) => (
              <th scope="col" key={c} className="num">{COMPONENTS[c]}</th>
            ))}
            <th scope="col" className="num">Total</th>
          </tr>
        </thead>
        <tbody>
          {BLOOD_GROUPS.map((group) => {
            const row = counts?.[group] || {};
            const total = COMPONENT_KEYS.reduce((sum, c) => sum + (row[c] || 0), 0);
            const low = lowGroups.includes(group);
            return (
              <tr key={group}>
                <th scope="row">
                  <BloodGroupChip group={group} /> {low && <span className="badge badge--amber">Low</span>}
                </th>
                {COMPONENT_KEYS.map((c) => (
                  <td key={c} className={`num stock-table__cell stock-table__cell--${level(row[c] || 0)}`}>{row[c] || 0}</td>
                ))}
                <td className="num"><strong>{total}</strong></td>
              </tr>
            );
          })}
        </tbody>
      </table>
    </div>
  );
}
