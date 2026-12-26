import { useRef, useState } from "react";
import FormField from "../../components/FormField";
import Icon from "../../components/Icon";
import { Avatar, Card, Skeleton } from "../../components/ui";
import useAuth from "../../controllers/useAuth";
import useLoader from "../../controllers/useLoader";
import useToast from "../../controllers/useToast";
import { getProfile, resizeImage, updateProfile } from "../../services/profile.service";
import { apiError } from "../../services/admin.service";
import { PROFILE_SECTIONS } from "../../routes/profileSections";
import { ROLES } from "../../utils/roles";
import { formatDate } from "../../utils/format";
import ChangePasswordCard from "./ChangePasswordCard";
import "./ProfilePage.css";

const BIO_MAX = 500;

/** P3: "My profile" — the same page for every role, opened from the sidebar profile card. */
export default function ProfilePage() {
  const { user, updateUser } = useAuth();
  const toast = useToast();
  const fileRef = useRef(null);
  const [reload, setReload] = useState(0);
  const { data: profile } = useLoader(getProfile, `profile-${reload}`);
  const [draft, setDraft] = useState(null); // { fullName, bio } while editing
  const [errors, setErrors] = useState({});
  const [saving, setSaving] = useState(false);
  const [photoBusy, setPhotoBusy] = useState(false);

  const sections = PROFILE_SECTIONS[user.role] || [];
  const form = draft || { fullName: profile?.fullName || "", bio: profile?.bio || "" };
  const changed = profile && (form.fullName !== profile.fullName || form.bio !== profile.bio);

  const set = (field) => (e) => {
    setDraft({ ...form, [field]: e.target.value });
    setErrors((er) => ({ ...er, [field]: undefined }));
  };

  const saveDetails = async (e) => {
    e.preventDefault();
    if (!form.fullName.trim()) return setErrors({ fullName: "Enter your full name" });
    setSaving(true);
    try {
      const saved = await updateProfile({ fullName: form.fullName.trim(), bio: form.bio.trim() });
      updateUser({ fullName: saved.fullName });
      setDraft(null);
      setReload((n) => n + 1);
      toast.success("Profile saved", "Your details were updated.");
    } catch (err) {
      const { message, fields } = apiError(err);
      setErrors(fields);
      if (!Object.keys(fields).length) toast.error("Could not save", message);
    }
    setSaving(false);
  };

  const savePhoto = async (avatar) => {
    setPhotoBusy(true);
    try {
      const saved = await updateProfile({ avatar });
      updateUser({ avatar: saved.avatar });
      setReload((n) => n + 1);
      toast.success(avatar ? "Photo updated" : "Photo removed", avatar ? "Looking good!" : "Your initials are shown instead.");
    } catch (err) {
      toast.error("Could not save the photo", apiError(err).message);
    }
    setPhotoBusy(false);
  };

  const choosePhoto = async (e) => {
    const file = e.target.files?.[0];
    e.target.value = ""; // allow choosing the same file again later
    if (!file) return;
    try {
      await savePhoto(await resizeImage(file));
    } catch (err) {
      toast.error("Could not use this photo", err.message);
    }
  };

  return (
    <>
      <section className="card profile-hero">
        <div className="profile-hero__photo">
          <Avatar name={user.fullName} src={user.avatar} size="lg" />
          <button type="button" className="profile-hero__camera" onClick={() => fileRef.current.click()}
            disabled={photoBusy} aria-label="Change profile photo">
            {photoBusy ? <span className="spinner" aria-hidden="true" /> : <Icon name="camera" />}
          </button>
          <input ref={fileRef} type="file" accept="image/jpeg,image/png,image/webp" hidden onChange={choosePhoto} />
        </div>
        <div className="profile-hero__text">
          <h3>{user.fullName}</h3>
          <p>{user.email}</p>
          <div className="profile-hero__badges">
            <span className="badge badge--red">{ROLES[user.role].label}</span>
            {user.institution && <span className="badge badge--blue">{user.institution.name}</span>}
          </div>
          {profile && <p className="profile-hero__since">Member since {formatDate(profile.memberSince)}</p>}
        </div>
        <div className="profile-hero__actions">
          <button type="button" className="btn btn--ghost btn--sm" onClick={() => fileRef.current.click()} disabled={photoBusy}>
            <Icon name="camera" /> {user.avatar ? "Change photo" : "Add photo"}
          </button>
          {user.avatar && (
            <button type="button" className="btn btn--danger btn--sm" onClick={() => savePhoto("")} disabled={photoBusy}>
              <Icon name="trash" /> Remove
            </button>
          )}
        </div>
      </section>

      <div className="profile-grid">
        <Card title="Personal details" icon="user">
          {!profile ? (
            <div className="profile-skeleton"><Skeleton width="60%" /><Skeleton /><Skeleton width="80%" /></div>
          ) : (
            <form className="modal-form" onSubmit={saveDetails} noValidate>
              <FormField label="Full name" name="fullName" icon="user" value={form.fullName}
                error={errors.fullName} onChange={set("fullName")} />
              <FormField label="Email (used to log in)" name="email" icon="mail" value={profile.email} readOnly
                hint="Ask the admin if your email must change." />
              <FormField label="About me (optional)" name="bio" as="textarea" maxLength={BIO_MAX}
                placeholder="e.g. Regular donor since 2022. Happy to help at camps in Kandy."
                value={form.bio} error={errors.bio} onChange={set("bio")}
                hint={`${form.bio.length}/${BIO_MAX} characters`} />
              <div className="modal-actions">
                {changed && (
                  <button type="button" className="btn btn--ghost" onClick={() => setDraft(null)}>Cancel</button>
                )}
                <button type="submit" className="btn btn--primary" disabled={!changed || saving}>
                  {saving && <span className="spinner" aria-hidden="true" />}
                  Save changes
                </button>
              </div>
            </form>
          )}
        </Card>

        <ChangePasswordCard />
      </div>

      {/* Role-specific cards (donor details, sponsor details, hospital info …) from routes/profileSections.js */}
      {sections.map((Section) => (
        <Section key={Section.name} />
      ))}
    </>
  );
}
