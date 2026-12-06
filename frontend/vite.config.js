import react from '@vitejs/plugin-react'
import { defineConfig } from 'vite'

// The Rails API runs on :3000 (bin/rails server). /api is proxied so the
// browser talks to one origin in development.
export default defineConfig({
  plugins: [react()],
  server: {
    port: 5173,
    proxy: {
      '/api': 'http://localhost:3000',
    },
  },
})
