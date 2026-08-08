# DVS Assignment

Data Visualization and Storytelling (DVS) assignment dashboard built with [Streamlit](https://streamlit.io/).

A live deployment is available at: https://2025em1300308-dvs-assignment.streamlit.app/

## Prerequisites

- [uv](https://docs.astral.sh/uv/) (>= 0.4) installed on your machine.
- Python 3.14 or later (managed automatically by uv as needed).

## Install dependencies with uv

Create the virtual environment and install the project dependencies (`streamlit`, `pandas`, `numpy`, `altair`) from `pyproject.toml` / `uv.lock`:

```sh
uv sync
```

> This creates a `.venv/` folder inside the project. No system-wide installs or manual `pip install` steps are needed.

If you only want a fresh environment without installing the locked versions, you can instead run:

```sh
uv venv
uv pip install streamlit pandas numpy altair
```

## Run the app

```sh
uv run streamlit run app.py
```

`uv run` runs the command inside the project's virtual environment, so no explicit activate step is required.

Streamlit will print the app's local URL (by default http://localhost:8501) and open it in your browser.

### Options

Run on a specific port:

```sh
uv run streamlit run app.py --server.port 8080
```

Disable opening the browser automatically (useful when running on a remote server):

```sh
uv run streamlit run app.py --server.headless true
```

## Project structure

- `app.py` — main Streamlit application
- `theme.py` — Streamlit theme configuration
- `VAHAN_Dataset_Cleaned_Final.csv` — cleaned dataset used by the app
