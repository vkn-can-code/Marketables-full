/** @type {import('tailwindcss').Config} */
export default {
  content: [
    "./index.html",
    "./src/**/*.{js,ts,jsx,tsx}",
  ],
  theme: {
    extend: {
      colors: {
        'brand-primary': '#0056D2',
        'brand-secondary': '#1C1D1F',
        'brand-light': '#F5F5F7',
        'brand-border': '#D1D7DC',
        'brand-blue-light': '#EBF3FF',
      }
    },
  },
  plugins: [],
}
