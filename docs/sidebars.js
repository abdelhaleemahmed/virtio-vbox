/** @type {import('@docusaurus/plugin-content-docs').SidebarsConfig} */
const sidebars = {
  docsSidebar: [
    'intro',
    {
      type: 'category',
      label: 'Building Boxes',
      items: [
        'building/quickstart',
        'building/variables',
      ],
    },
    {
      type: 'category',
      label: 'VirtualBox',
      items: [
        'virtualbox/vdi-disk-format',
      ],
    },
  ],
};

module.exports = sidebars;
