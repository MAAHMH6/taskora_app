/** @type {import('tailwindcss').Config} */
export default {
  content: ['./index.html', './src/**/*.{js,ts,jsx,tsx}'],
  theme: {
    extend: {
      fontFamily: {
        sans: ['Manrope', 'system-ui', '-apple-system', 'sans-serif'],
      },
      colors: {
        bg: 'var(--bg)',
        s1: 'var(--s1)',
        s2: 'var(--s2)',
        s3: 'var(--s3)',
        line: 'var(--line)',
        tx: 'var(--tx)',
        mu: 'var(--mu)',
        ac: 'var(--ac)',
        onac: 'var(--onac)',
        ok: 'var(--ok)',
        wn: 'var(--wn)',
        er: 'var(--er)',
        bl: 'var(--bl)',
        pu: 'var(--pu)',
        pk: 'var(--pk)',
        or: 'var(--or)',
      },
      borderRadius: {
        card: 'var(--r)',
      },
    },
  },
  plugins: [],
};
