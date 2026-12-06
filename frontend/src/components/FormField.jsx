import { MenuItem, TextField } from '@mui/material'

/**
 * Labelled input with server-side field errors (Rails `fields` map).
 * options: array of strings or { value, label } for a select.
 */
export default function FormField({ name, label, value, onChange, errors, options, ...props }) {
  const fieldErrors = errors?.[name]
  const helper = fieldErrors?.length ? fieldErrors.join('. ') : props.helperText
  return (
    <TextField
      id={`field-${name}`}
      name={name}
      label={label}
      value={value ?? ''}
      onChange={(e) => onChange(name, e.target.value)}
      error={Boolean(fieldErrors?.length)}
      select={Boolean(options)}
      {...props}
      helperText={helper}
    >
      {options?.map((o) => {
        const opt = typeof o === 'object' ? o : { value: o, label: o }
        return <MenuItem key={opt.value} value={opt.value}>{opt.label}</MenuItem>
      })}
    </TextField>
  )
}
