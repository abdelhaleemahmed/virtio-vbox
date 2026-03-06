// @ts-check
// `@type` JSDoc annotations allow editor autocompletion and type checking
// (when paired with `@ts-check`).

/** @type {import('@docusaurus/types').Config} */
const config = {
  title: 'Bento',
  tagline: 'Packer templates for building minimal Vagrant base boxes',
  favicon: 'img/favicon.ico',

  // Update this to your repo's GitHub Pages URL when deploying
  url: 'https://chef.github.io',
  baseUrl: '/bento/',

  organizationName: 'chef',
  projectName: 'bento',

  onBrokenLinks: 'throw',
  onBrokenMarkdownLinks: 'warn',

  i18n: {
    defaultLocale: 'en',
    locales: ['en'],
  },

  presets: [
    [
      'classic',
      /** @type {import('@docusaurus/preset-classic').Options} */
      ({
        docs: {
          sidebarPath: './sidebars.js',
          editUrl: 'https://github.com/chef/bento/tree/main/docs/',
        },
        blog: false,
        theme: {
          customCss: './src/css/custom.css',
        },
      }),
    ],
  ],

  themeConfig:
    /** @type {import('@docusaurus/preset-classic').ThemeConfig} */
    ({
      navbar: {
        title: 'Bento',
        items: [
          {
            type: 'docSidebar',
            sidebarId: 'docsSidebar',
            position: 'left',
            label: 'Docs',
          },
          {
            href: 'https://github.com/chef/bento',
            label: 'GitHub',
            position: 'right',
          },
        ],
      },
      footer: {
        style: 'dark',
        links: [
          {
            title: 'Docs',
            items: [
              { label: 'Introduction', to: '/docs/intro' },
              { label: 'Building Boxes', to: '/docs/building/quickstart' },
              { label: 'VirtualBox VDI', to: '/docs/virtualbox/vdi-disk-format' },
            ],
          },
          {
            title: 'Community',
            items: [
              {
                label: 'GitHub',
                href: 'https://github.com/chef/bento',
              },
            ],
          },
        ],
        copyright: `Copyright © ${new Date().getFullYear()} Chef Software. Built with Docusaurus.`,
      },
      prism: {
        additionalLanguages: ['bash', 'hcl', 'ruby', 'yaml'],
      },
    }),
};

module.exports = config;
