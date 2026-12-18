import api, { tokenStore } from "./api";

// P3: the logged-in user's OWN profile and password (every role)

function toProfile(p) {
  return {
    id: p.id,
    email: p.email,
    fullName: p.full_name,
    role: p.role,
    institution: p.institution,
    avatar: p.avatar || null,
    bio: p.bio || "",
    memberSince: p.member_since,
  };
}

/** GET /profile */
export async function getProfile() {
  const { data } = await api.get("/profile");
  return toProfile(data.profile);
}

/** PATCH /profile — only the fields passed are changed. avatar: "" removes the picture. */
export async function updateProfile(changes) {
  const body = {};
  if ("fullName" in changes) body.full_name = changes.fullName;
  if ("bio" in changes) body.bio = changes.bio;
  if ("avatar" in changes) body.avatar = changes.avatar ?? "";
  const { data } = await api.patch("/profile", { profile: body });
  return toProfile(data.profile);
}

/** PATCH /profile/password — keeps this browser logged in with the new token; other devices are logged out. */
export async function changePassword({ currentPassword, password, confirmPassword }) {
  const { data } = await api.patch("/profile/password", {
    password_change: { current_password: currentPassword, password, password_confirmation: confirmPassword },
  });
  tokenStore.replace(data.token);
}

/**
 * Turns a chosen photo into a small square JPEG (256 × 256) before upload,
 * so pictures stay small (usually 15–40 KB) and can be saved in the database.
 */
export function resizeImage(file, size = 256) {
  return new Promise((resolve, reject) => {
    if (!/^image\/(jpeg|png|webp)$/.test(file.type)) {
      reject(new Error("Please choose a JPG, PNG or WebP image."));
      return;
    }
    if (file.size > 8 * 1024 * 1024) {
      reject(new Error("That photo is too large. Please choose one under 8 MB."));
      return;
    }
    const url = URL.createObjectURL(file);
    const img = new Image();
    img.onload = () => {
      const side = Math.min(img.width, img.height); // crop the middle square
      const canvas = document.createElement("canvas");
      canvas.width = size;
      canvas.height = size;
      const ctx = canvas.getContext("2d");
      ctx.fillStyle = "#fff";
      ctx.fillRect(0, 0, size, size);
      ctx.drawImage(img, (img.width - side) / 2, (img.height - side) / 2, side, side, 0, 0, size, size);
      URL.revokeObjectURL(url);
      resolve(canvas.toDataURL("image/jpeg", 0.85));
    };
    img.onerror = () => {
      URL.revokeObjectURL(url);
      reject(new Error("This file could not be read as an image."));
    };
    img.src = url;
  });
}
