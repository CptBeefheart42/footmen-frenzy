"""Sphinx configuration for Footmen Frenzy gameplay requirements and specifications."""
project = "Footmen Frenzy"
author = "Footmen Frenzy Maintainers"

extensions = [
    "myst_parser",
    "sphinx_needs",
]

source_suffix = {
    ".md": "markdown",
}

root_doc = "index"

exclude_patterns = [
    "_build",
    "release-notes/**",
    "*.txt",
]

myst_enable_extensions = [
    "colon_fence",
    "deflist",
    "tasklist",
]

html_theme = "furo"
html_title = "Footmen Frenzy Specifications"

needs_id_regex = r"^REQ-[A-Z]+-[0-9]{3}$"
needs_id_required = True

needs_types = [
    {
        "directive": "req",
        "title": "Requirement",
        "prefix": "REQ-",
        "color": "#BFD8D2",
        "style": "node",
    },
]

needs_extra_options = [
    "map",
    "priority",
    "coverage",
    "tests",
]

needs_statuses = [
    {"name": "active", "description": "Required live gameplay or platform behavior"},
    {"name": "draft", "description": "Proposed or under review"},
    {"name": "deprecated", "description": "Retired behavior kept for history"},
]
