import RequestStatusBadge from "./RequestStatusBadge";
import "./RecentRequestsTable.css";

const COMPONENT_LABELS = {
  whole_blood: "Whole blood",
  red_cells: "Red cells",
  plasma: "Plasma",
  platelets: "Platelets",
};

export default function RecentRequestsTable({ requests, onOpenRequest }) {
  if (requests.length === 0) {
    return (
      <p className="recent-requests-table__empty">
        No blood requests have been submitted.
      </p>
    );
  }

  return (
    <div className="recent-requests-table__wrapper">
      <table className="recent-requests-table">
        <thead>
          <tr>
            <th scope="col">Request</th>
            <th scope="col">Blood group</th>
            <th scope="col">Component</th>
            <th scope="col">Requested</th>
            <th scope="col">Status</th>
            {onOpenRequest && <th scope="col">Action</th>}
          </tr>
        </thead>

        <tbody>
          {requests.map((request) => (
            <tr key={request.id}>
              <td>REQ-{request.id}</td>
              <td>{request.bloodGroup}</td>
              <td>
                {request.componentLabel ||
                  COMPONENT_LABELS[request.componentType] ||
                  "Unknown component"}
              </td>
              <td>{request.quantityRequested}</td>
              <td>
                <RequestStatusBadge status={request.status} />
              </td>
              {onOpenRequest && (
                <td>
                  <button
                    type="button"
                    className="recent-requests-table__action"
                    onClick={() => onOpenRequest(request.id)}
                  >
                    View
                  </button>
                </td>
              )}
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}
