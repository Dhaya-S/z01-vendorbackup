/** @type {import('tailwindcss').Config} */
export default {
  content: [
    "./index.html",
    "./src/**/*.{js,ts,jsx,tsx}",
  ],
  theme: {
    extend: {
      colors: {
        primary: '#673AB7',
        primaryLight: '#F3E5F5',
      }
    },
  },
  plugins: [],
}
