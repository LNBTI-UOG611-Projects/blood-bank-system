import { useCallback, useEffect, useRef, useState } from 'react'

/**
 * Loads data from a service function. Returns { data, error, loading, reload, loadedAt }.
 * `loadedAt` is shown as "last updated" on stock/queue views (FR-41).
 */
export function useApi(fn, deps = []) {
  const [state, setState] = useState({ data: null, error: null, loading: true, loadedAt: null })
  const fnRef = useRef(fn)
  fnRef.current = fn

  const reload = useCallback(async () => {
    setState((s) => ({ ...s, loading: true }))
    try {
      const data = await fnRef.current()
      setState({ data, error: null, loading: false, loadedAt: new Date() })
    } catch (error) {
      setState((s) => ({ ...s, error, loading: false }))
    }
    // eslint-disable-next-line react-hooks/exhaustive-deps
  }, deps)

  useEffect(() => {
    reload()
  }, [reload])

  return { ...state, reload }
}

/**
 * Wraps a mutation. A success message is shown only after the server confirms
 * the commit (EXPERIENCE.md: toast/inline alert). Returns undefined on failure
 * and keeps the error for <ErrorAlert>.
 */
export function useMutation() {
  const [busy, setBusy] = useState(false)
  const [error, setError] = useState(null)
  const [notice, setNotice] = useState(null)

  const run = useCallback(async (fn, successMessage) => {
    setBusy(true)
    setError(null)
    setNotice(null)
    try {
      const result = await fn()
      if (successMessage) setNotice(successMessage)
      return result
    } catch (e) {
      setError(e)
      return undefined
    } finally {
      setBusy(false)
    }
  }, [])

  return { run, busy, error, notice, setError, setNotice }
}
