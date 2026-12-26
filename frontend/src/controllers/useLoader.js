import { useEffect, useRef, useState } from "react";

/**
 * Loads data from the API and reloads it whenever `key` changes.
 *
 *   const { data, loading, error } = useLoader(() => listUsers(filters), JSON.stringify(filters));
 *
 * While new data is loading, the old data stays on screen (no flicker).
 * A slow old request can never overwrite a newer one.
 */
export default function useLoader(load, key) {
  const loadRef = useRef(load);
  const [result, setResult] = useState({ key: null, data: null, error: null });

  // Always call the newest version of `load`
  useEffect(() => {
    loadRef.current = load;
  });

  useEffect(() => {
    let current = true;
    loadRef.current().then(
      (data) => current && setResult({ key, data, error: null }),
      (error) => current && setResult((old) => ({ key, data: old.data, error }))
    );
    return () => {
      current = false; // this request is out of date: ignore its answer
    };
  }, [key]);

  return { data: result.data, error: result.error, loading: result.key !== key };
}
