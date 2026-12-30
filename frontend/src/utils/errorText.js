/** The text of an API error for a pop-up: the first field message, then the general error, then the fallback. */
export default function errorText(error, fallback) {
  const data = error.response?.data;
  const first = Object.values(data?.errors || {}).flat()[0];
  return first || data?.error || fallback;
}
