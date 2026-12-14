"""Load the Our World in Data COVID file into DuckDB, run every query in covid_analysis.sql
and save each result to results/<name>.csv, plus the charts in figures/.

1. Download owid-covid-data.csv from
   https://github.com/owid/covid-19-data/tree/master/public/data into data/
2. pip install -r requirements.txt
3. python run_analysis.py
"""
import re
from pathlib import Path

import duckdb
import matplotlib

matplotlib.use("Agg")
import matplotlib.pyplot as plt

DATA = Path("data/owid-covid-data.csv")
RESULTS, FIGURES = Path("results"), Path("figures")
RESULTS.mkdir(exist_ok=True)
FIGURES.mkdir(exist_ok=True)

DEATH_COLS = "iso_code, continent, location, date, population, total_cases, new_cases, total_deaths, new_deaths"
VAC_COLS = ("iso_code, continent, location, date, new_vaccinations, total_vaccinations, "
            "people_vaccinated, people_fully_vaccinated")


def main() -> None:
    con = duckdb.connect()
    con.execute(f"CREATE TABLE owid AS SELECT * FROM read_csv_auto('{DATA}', sample_size=-1)")
    # Same two-table structure as the original SQL Server project.
    con.execute(f"CREATE TABLE CovidDeaths AS SELECT {DEATH_COLS} FROM owid")
    con.execute(f"CREATE TABLE CovidVaccinations AS SELECT {VAC_COLS} FROM owid")

    sql = Path("covid_analysis.sql").read_text()
    blocks = re.split(r"^-- name: (\S+)\s*$", sql, flags=re.M)[1:]
    results = {}
    for name, query in zip(blocks[::2], blocks[1::2]):
        df = con.sql(query.strip().rstrip(";")).df()
        df.to_csv(RESULTS / f"{name}.csv", index=False)
        results[name] = df
        print(f"\n== {name} ({len(df)} rows)\n{df.head(10).to_string(index=False)}")

    # Chart 1: South Africa's waves
    m = results["07_south_africa_monthly"]
    fig, ax = plt.subplots(figsize=(9, 3.6))
    ax.bar(m["month"], m["new_deaths"], width=25, color="#c0392b")
    ax.set_title("South Africa: reported COVID-19 deaths per month")
    ax.set_xlim(m["month"].min(), m.loc[m["new_deaths"] > 0, "month"].max() + (m["month"].iloc[1] - m["month"].iloc[0]))
    ax.set_ylabel("Deaths")
    # Peak month of each of South Africa's four main waves
    waves = {"1st wave": ("2020-06", "2020-10"), "Beta": ("2020-11", "2021-04"),
             "Delta": ("2021-05", "2021-10"), "Omicron": ("2021-11", "2022-04")}
    for label, (start, end) in waves.items():
        w = m[(m["month"] >= start) & (m["month"] <= end)]
        peak = w.loc[w["new_deaths"].idxmax()]
        ax.annotate(f"{label}\n{peak['month']:%b %Y}", (peak["month"], peak["new_deaths"]),
                    textcoords="offset points", xytext=(0, 4), ha="center", fontsize=8)
    ax.set_ylim(0, m["new_deaths"].max() * 1.18)
    fig.tight_layout()
    fig.savefig(FIGURES / "south_africa_waves.png", dpi=120)
    plt.close(fig)

    # Chart 2: South Africa vs comparison groups
    c = results["05_south_africa_vs_world"].set_index("location")
    fig, axes = plt.subplots(1, 2, figsize=(10, 3.4))
    colors = ["#c0392b" if loc == "South Africa" else "#9aa5b1" for loc in c.index]
    axes[0].barh(c.index, c["deaths_per_million"], color=colors)
    axes[0].set_title("Reported deaths per million")
    axes[1].barh(c.index, c["pct_fully_vaccinated"], color=colors)
    axes[1].set_title("% of population fully vaccinated")
    for ax, col in zip(axes, ["deaths_per_million", "pct_fully_vaccinated"]):
        ax.invert_yaxis()
        for i, v in enumerate(c[col]):
            ax.text(v, i, f" {v:,.0f}" if col == "deaths_per_million" else f" {v:.0f}%", va="center", fontsize=9)
        ax.set_xlim(0, c[col].max() * 1.25)
    axes[1].set_yticklabels([])
    fig.tight_layout()
    fig.savefig(FIGURES / "south_africa_vs_world.png", dpi=120)
    plt.close(fig)


if __name__ == "__main__":
    main()
