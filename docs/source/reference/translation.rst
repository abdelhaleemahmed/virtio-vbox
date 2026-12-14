Translation
===========

Reference for translating the virtio-vbox documentation. The English source is written in
reStructuredText; the Arabic version is produced with Sphinx's gettext workflow and
``sphinx-intl``. The English site is published at
https://abdelhaleemahmed.github.io/virtio-vbox/ and the Arabic site at
https://abdelhaleemahmed.github.io/virtio-vbox/ar/.


Translation files
-----------------

The Arabic translations live in ``.po`` files, one per page:

.. code-block:: text

   docs/source/locale/ar/LC_MESSAGES/<page>.po

Each entry pairs an English paragraph (``msgid``) with its Arabic translation (``msgstr``).
Code, commands, file names and product names stay in English.

You can edit the ``.po`` files with any PO editor (for example Poedit) or a text editor, or
pre-translate them with a machine-translation tool and then review the result. Entries marked
``#, fuzzy`` are ignored by Sphinx until the translation is checked and the flag is removed.


How to translate the docs
-------------------------

**Step 1: Extract translatable strings**

.. code-block:: bash

   cd docs
   python -m sphinx -b gettext source build/gettext

This creates ``.pot`` files in ``build/gettext/``.

**Step 2: Create or update .po files for Arabic**

.. code-block:: bash

   python -m sphinx_intl update -p build/gettext -l ar

This creates or updates the ``.po`` files under ``source/locale/ar/LC_MESSAGES/``. Changed
English paragraphs are marked ``#, fuzzy``; new ones get an empty ``msgstr``.

**Step 3: Translate the .po files**

Fill in every empty ``msgstr``, correct every fuzzy entry and remove its ``#, fuzzy`` flag.

**Step 4: Build the translated docs**

.. code-block:: bash

   cd docs
   SPHINX_LANG=ar python -m sphinx -b html -D language=ar source build/html/ar

``SPHINX_LANG=ar`` makes ``conf.py`` load the right-to-left stylesheet and the Arabic UI
strings. On Windows, ``build-docs.bat html-ar`` sets it for you.

**Step 5: Review the output**

Open ``build/html/ar/index.html`` in a browser to check the translation and the RTL layout.
The language switcher in the sidebar expects the Arabic build in the ``ar/`` folder inside
the English build, the same layout as the published site.


Quick command summary
---------------------

.. list-table::
   :header-rows: 1
   :widths: 40 60

   * - Task
     - Command
   * - Extract strings
     - ``python -m sphinx -b gettext source build/gettext``
   * - Create/update .po files
     - ``python -m sphinx_intl update -p build/gettext -l ar``
   * - Build English HTML
     - ``python -m sphinx -b html source build/html``
   * - Build Arabic HTML
     - ``SPHINX_LANG=ar python -m sphinx -b html -D language=ar source build/html/ar``


Related pages
-------------

- :doc:`contributing` -- how to modify the project
