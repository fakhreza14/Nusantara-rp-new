import firebaseRulesPlugin from '@firebase/eslint-plugin-security-rules';

export default [
  {
    ignores: ['dist/**/*', 'node_modules/**/*', 'NUSANTARA_LIFE_RP/**/*', 'src-tauri/**/*'],
  },
  firebaseRulesPlugin.configs['flat/recommended'],
];
