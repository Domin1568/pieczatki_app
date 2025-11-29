module.exports = {
    root: true,
    env: { node: true, es6: true },
    extends: ['eslint:recommended'],
    parserOptions: { ecmaVersion: 2020 },
    rules: {
        'linebreak-style': 'off',
        'indent': 'off',
        'object-curly-spacing': 'off',
        'max-len': 'off',
        'comma-dangle': 'off',
        'no-mixed-spaces-and-tabs': 'off',
    },
};
