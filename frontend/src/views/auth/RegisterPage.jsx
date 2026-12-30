import { useState } from "react";
import { Link, Navigate, useNavigate, useSearchParams } from "react-router-dom";
import AuthLayout from "../../layouts/AuthLayout";
import FormField from "../../components/FormField";
import PasswordInput from "../../components/PasswordInput";
import PasswordStrength from "../../components/PasswordStrength";
import { validateRegister } from "../../utils/validators";
import useAuth from "../../controllers/useAuth";
import useToast from "../../controllers/useToast";
import { errorMessage, fieldErrors } from "../../services/auth.service";
import { dashboardPath } from "../../utils/roles";
import "./RegisterPage.css";

// FR-02: only donors and sponsors create their own accounts. Staff accounts come from the Admin.
const ACCOUNT_TYPES = [
  { value: "donor", title: "Blood donor", text: "Get camp alerts and see your donations" },
  { value: "sponsor", title: "Sponsor", text: "Support donation camps with your organisation" },
];

const SPONSOR_TYPES = [
  { value: "organisation", label: "Organisation" },
  { value: "person", label: "Individual" },
];

export default function RegisterPage() {
  const { user, register } = useAuth();
  const toast = useToast();
  const navigate = useNavigate();
  const [params] = useSearchParams();

  const [form, setForm] = useState({
    role: params.get("type") === "sponsor" ? "sponsor" : "donor",
    fullName: "",
    email: "",
    password: "",
    confirmPassword: "",
    // Only used (and only shown) for sponsors
    sponsorType: "organisation",
    organisationName: "",
    phone: "",
  });
  const [errors, setErrors] = useState({});
  const [loading, setLoading] = useState(false);

  // Already logged in? No need to register.
  if (user) return <Navigate to={dashboardPath(user.role)} replace />;

  const update = (e) => {
    const { name, value } = e.target;
    setForm((f) => ({ ...f, [name]: value }));
    if (errors[name]) setErrors((err) => ({ ...err, [name]: undefined }));
  };

  const handleSubmit = async (e) => {
    e.preventDefault();
    const found = validateRegister(form);
    setErrors(found);
    if (Object.keys(found).length) {
      toast.error("Please check the form", "Some fields need your attention.");
      return;
    }

    setLoading(true);
    try {
      const created = await register(form);
      toast.success(
        `Welcome, ${created.fullName.split(" ")[0]}!`,
        `Your ${created.role} account was created and you are now logged in.`
      );
      navigate(dashboardPath(created.role), { replace: true }); // logged in straight away
    } catch (err) {
      const perField = fieldErrors(err); // 422: e.g. { email: "Email has already been taken" }
      if (Object.keys(perField).length) {
        setErrors(perField);
        toast.error("Could not create the account", Object.values(perField)[0]);
      } else {
        toast.error("Could not create the account", errorMessage(err));
      }
      setLoading(false);
    }
  };

  const isSponsor = form.role === "sponsor";

  return (
    <AuthLayout
      headline={isSponsor ? "Support a donation camp." : "Become a blood donor."}
      text={
        isSponsor
          ? "Offer food, venues or publicity for donation camps and track every offer in one place."
          : "One donation can help up to three patients. Register once, and we will let you know when a camp is near you."
      }
    >
      <h2 className="auth-title">Create your account</h2>
      <p className="auth-subtitle">You will use your email and password to log in.</p>

      <form className="auth__form" onSubmit={handleSubmit} noValidate>
        <fieldset className="account-type">
          <legend>I am registering as</legend>
          {ACCOUNT_TYPES.map((type) => (
            <label key={type.value} className="account-type__option">
              <input
                type="radio"
                name="role"
                value={type.value}
                checked={form.role === type.value}
                onChange={update}
              />
              <strong>{type.title}</strong>
              <span>{type.text}</span>
            </label>
          ))}
          {errors.role && <p className="account-type__error">{errors.role}</p>}
        </fieldset>

        <FormField
          label={isSponsor ? "Your name (contact person)" : "Full name"}
          name="fullName"
          autoComplete="name"
          placeholder="e.g. Kasuni Silva"
          icon="user"
          autoFocus
          value={form.fullName}
          onChange={update}
          error={errors.fullName}
        />
        {isSponsor && (
          <>
            <div className="field-row">
              <FormField
                label="Sponsor type"
                name="sponsorType"
                as="select"
                options={SPONSOR_TYPES}
                placeholder="Choose…"
                value={form.sponsorType}
                onChange={update}
                error={errors.sponsorType}
              />
              <FormField
                label="Phone"
                name="phone"
                type="tel"
                autoComplete="tel"
                placeholder="0112345678"
                value={form.phone}
                onChange={update}
                error={errors.phone}
              />
            </div>
            {form.sponsorType === "organisation" && (
              <FormField
                label="Organisation name"
                name="organisationName"
                autoComplete="organization"
                placeholder="e.g. Lanka Foods (Pvt) Ltd"
                icon="building"
                value={form.organisationName}
                onChange={update}
                error={errors.organisationName}
              />
            )}
          </>
        )}
        <FormField
          label="Email"
          name="email"
          type="email"
          autoComplete="email"
          placeholder="name@email.com"
          icon="mail"
          value={form.email}
          onChange={update}
          error={errors.email}
        />
        <div className="field-row">
          <PasswordInput
            name="password"
            autoComplete="new-password"
            placeholder="At least 8 characters"
            value={form.password}
            onChange={update}
            error={errors.password}
          />
          <PasswordInput
            label="Confirm password"
            name="confirmPassword"
            autoComplete="new-password"
            placeholder="Type it again"
            value={form.confirmPassword}
            onChange={update}
            error={errors.confirmPassword}
          />
        </div>
        <PasswordStrength password={form.password} />

        <button type="submit" className="btn btn--primary btn--lg btn--block" disabled={loading}>
          {loading ? (
            <>
              <span className="spinner" aria-hidden="true" /> Creating account…
            </>
          ) : (
            `Create ${isSponsor ? "sponsor" : "donor"} account`
          )}
        </button>
      </form>

      <p className="auth-switch">
        Already registered?{" "}
        <Link to="/login" className="text-link">
          Log in
        </Link>
      </p>
    </AuthLayout>
  );
}
