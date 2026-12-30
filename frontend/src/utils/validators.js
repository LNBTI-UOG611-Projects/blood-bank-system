// Form validation rules, kept in one place so every form uses the same checks.
// Numbers match the Admin "Rule settings" screen (minimum age 18).

const EMAIL_RE = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
const SL_PHONE_RE = /^0\d{9}$/; // any Sri Lankan number, mobile or landline
const SL_MOBILE_RE = /^07\d{8}$/; // Sri Lankan mobile: 07X XXX XXXX

export const MIN_DONOR_AGE = 18;
export const MAX_DONOR_AGE = 60;

export function isEmail(value) {
  return EMAIL_RE.test(value.trim());
}

export function validateLogin({ email, password }) {
  const errors = {};
  if (!isEmail(email)) errors.email = "Enter the email address you registered with.";
  if (!password) errors.password = "Enter your password.";
  return errors;
}

/** Register form (account only). Same password rule as the server: at least 8 characters. */
export function validateRegister({ fullName, email, password, confirmPassword, role, sponsorType, organisationName = "", phone = "" }) {
  const errors = {};
  if (!["donor", "sponsor"].includes(role)) errors.role = "Choose donor or sponsor.";
  if (fullName.trim().length < 3) errors.fullName = "Enter your full name (or organisation name).";
  if (!isEmail(email)) errors.email = "Enter a valid email address.";
  if (password.length < 8) {
    errors.password = "Use at least 8 characters.";
  } else if (!/[A-Za-z]/.test(password) || !/\d/.test(password)) {
    errors.password = "Include at least one letter and one number.";
  }
  if (confirmPassword !== password) errors.confirmPassword = "Passwords do not match.";
  if (role === "sponsor") {
    if (!sponsorType) errors.sponsorType = "Choose organisation or individual.";
    if (sponsorType === "organisation" && organisationName.trim().length < 3) errors.organisationName = "Enter the organisation name.";
    if (!SL_PHONE_RE.test(phone.replace(/\s/g, ""))) errors.phone = "Enter a 10-digit phone number like 0112345678.";
  }
  return errors;
}

// Used later by the donor profile step (FR-05, FR-07): date of birth, blood group, phone, consent
export function ageFromDate(dateString) {
  const dob = new Date(dateString);
  const today = new Date();
  let age = today.getFullYear() - dob.getFullYear();
  const beforeBirthday =
    today.getMonth() < dob.getMonth() ||
    (today.getMonth() === dob.getMonth() && today.getDate() < dob.getDate());
  if (beforeBirthday) age -= 1;
  return age;
}

export function validatePersonalStep({ fullName, dateOfBirth, sex, bloodGroup, phone, district, consentGiven }) {
  const errors = {};
  if (fullName.trim().length < 3) errors.fullName = "Enter your full name.";
  if (!dateOfBirth) {
    errors.dateOfBirth = "Enter your date of birth.";
  } else {
    const age = ageFromDate(dateOfBirth);
    if (age < MIN_DONOR_AGE || age > MAX_DONOR_AGE) {
      errors.dateOfBirth = `Donors must be between ${MIN_DONOR_AGE} and ${MAX_DONOR_AGE} years old.`;
    }
  }
  if (!sex) errors.sex = "Select an option.";
  if (!bloodGroup) errors.bloodGroup = "Select your blood group.";
  if (!SL_MOBILE_RE.test(phone.replace(/\s/g, ""))) {
    errors.phone = "Enter a mobile number like 0771234567.";
  }
  if (!district) errors.district = "Select your district.";
  if (!consentGiven) errors.consentGiven = "We need your consent to keep donation records.";
  return errors;
}
