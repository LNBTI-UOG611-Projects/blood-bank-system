import api from "./api.js";

const data = (response) => response.data;

export const getTechnicianDashboard = () => api.get("/technician/dashboard").then(data);
export const listTechnicianDonors = (query = "") => api.get("/technician/donors", { params: { query } }).then((r) => r.data.donors);
export const listDonations = () => api.get("/technician/donations").then((r) => r.data.donations);
export const createDonation = (payload) => api.post("/technician/donations", payload).then(data);
export const listBloodUnits = (params = {}) => api.get("/technician/blood_units", { params }).then((r) => r.data.blood_units);
export const getBloodUnit = (id) => api.get(`/technician/blood_units/${id}`).then(data);
export const registerBloodUnit = (bloodUnit) => api.post("/technician/blood_units", { blood_unit: bloodUnit }).then((r) => r.data.blood_unit);
export const recordScreening = (id, screening) => api.post(`/technician/blood_units/${id}/screening`, { screening }).then((r) => r.data.blood_unit);
export const discardBloodUnit = (id, reason) => api.post(`/technician/blood_units/${id}/discard`, { reason }).then((r) => r.data.blood_unit);
export const listTechnicianRequests = () => api.get("/technician/blood_requests").then((r) => r.data.blood_requests);
export const getTechnicianRequest = (id) => api.get(`/technician/blood_requests/${id}`).then(data);
export const reserveUnits = (id, unitIds) => api.post(`/technician/blood_requests/${id}/reserve`, { unit_ids: unitIds }).then((r) => r.data.reservations);
export const listIssues = () => api.get("/technician/issues").then((r) => r.data.blood_issues);
export const initiateIssues = (reservationIds) => api.post("/technician/issues", { reservation_ids: reservationIds }).then((r) => r.data.blood_issues);
export const confirmIssue = (id) => api.post(`/technician/issues/${id}/confirm`).then((r) => r.data.blood_issue);
export const listDeferrals = () => api.get("/technician/deferrals").then((r) => r.data.donor_deferrals);
export const createDeferral = (donorDeferral) => api.post("/technician/deferrals", { donor_deferral: donorDeferral }).then((r) => r.data.donor_deferral);
