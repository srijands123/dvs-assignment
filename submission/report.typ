#set document(title: "VAHAN RTO Registration Analytics", author: "Srijan Delampady")
#set page(paper: "a4", margin: (top: 2.5cm, bottom: 2.5cm, left: 2.2cm, right: 2.2cm), numbering: "1")
#set text(font: "New Computer Modern", size: 10.5pt, lang: "en")
#set par(justify: true, leading: 0.65em)
#set heading(numbering: "1.1")

#show heading.where(level: 1): it => {
  v(0.8em)
  text(size: 15pt, weight: "bold", it)
  v(0.4em)
}
#show heading.where(level: 2): it => {
  v(0.6em)
  text(size: 12.5pt, weight: "bold", it)
  v(0.3em)
}

#show link: it => text(fill: rgb("#1F6FB2"), it)

#let figcap(body) = align(center, text(size: 9.5pt, style: "italic", body))

// ---------------------------------------------------------------
// Title block
// ---------------------------------------------------------------
#align(center)[
  #text(size: 20pt, weight: "bold")[VAHAN RTO Registration Analytics]
  #v(0.3em)
  #text(size: 12pt, style: "italic")[
    A Data-Storytelling Whitepaper --- design rationale, data pipeline, and visual framework
  ]
]

#v(1em)

#table(
  columns: (1fr, 2fr),
  stroke: 0.5pt + gray,
  inset: 8pt,
  align: (left, left),
  [*Field*], [*Submission Details*],
  [Course Title], [Data Visualization and Story Telling],
  [Assignment], [VAHAN RTO Registration Analytics (20% weightage)],
  [Data Source], [Synthesized VAHAN RTO dataset --- 3,700 registrations, 13 states/UTs, 2018--2024],
  [Platform], [Streamlit + Altair (declarative Vega-Lite) interactive dashboard],
  [Submitted By], [Srijan Delampady (2025em1300308)],
  [Faculty / Instructor], [Prof. \[Professor's Name\]],
  [Submission Date], [8 August 2026],
)

#v(0.5em)
*Live dashboard:* #link("https://2025em1300308-dvs-assignment.streamlit.app/")[https://2025em1300308-dvs-assignment.streamlit.app/]

#v(1em)

= Executive Summary & Deliverables

This whitepaper documents the design rationale, data-engineering pipeline, and storytelling framework behind an interactive Streamlit and Altair dashboard that analyses 3,700 vehicle registrations across 13 Indian states and union territories between 2018 and 2024. Every visual is built to answer one governing question --- is the fleet actually getting cleaner, and where is it not? --- through two engineered indices surfaced across three analytical tabs: a Macro Fuel Transition view, an OEM and Powertrain Strategy view, and a Regulatory and Data-Quality Audit.

The headline reading of the current selection is a Clean-Fuel Adoption Rate (CFAR) of *37.8%*, a Fleet Modernization Index (FMI) of *86.2%*, and a non-compliant share of *13.8%*. The central story is a sharp divergence between two kinds of change. Emission standards were transformed by regulation: the share of registrations on a modern standard climbs from 27% in 2018 to 88% in 2020 and 100% by 2024, a step change that lines up with the April 2020 BS6 mandate. The powertrain mix, left to the market, barely moved at all --- no fuel shifts by more than 1.7 percentage points across the whole period, and clean-fuel adoption oscillates in a narrow 37--40% band with no trend. Geography tells the same story: CFAR spans just 33.6--43.2% across states and correlates only weakly with FMI (r ≈ 0.22). Mandated change happened; voluntary change did not.

#block(
  inset: (left: 1em),
  stroke: (left: 2pt + gray),
)[
  #text(style: "italic")[
    *Scope note ---* with the national E20 (20% ethanol-blended petrol) rollout and the broader push on transport fuels making fuel policy a live topic, the analysis deliberately leans towards the macro impact of the fuel-type-derived metrics (CFAR and the year-on-year powertrain mix) and their relationship to the government's environmental direction --- the decarbonisation ambition captured in NITI Aayog's transport stocktake. The fuel-transition tab is therefore treated as the primary lens, with compliance and OEM strategy read against it.
  ]
]

= Data Preprocessing & Metric Engineering (Task 1)

== Data cleaning and integrity audits

The pipeline first parses registration dates, normalises the fuel vocabulary (collapsing the raw "EV" label into "Electric"), and derives a clean emission field: because the Bharat Stage scale rates tailpipe emissions, electric vehicles cannot carry a Bharat Stage number and are instead recorded as ZEV (zero-emission). It then reconstructs each record's RTO state from the office code embedded in the RTO string and validates it against the declared state, and it cross-checks powertrain plausibility --- for example, electric-only manufacturers such as Ola Electric and Ather recorded against a fossil fuel.

Running those checks against the delivered extract surfaced two genuine defects, which a companion script (`clean_data.py`) repairs deterministically. 675 records (18.2%) carried a State that contradicted the RTO office that issued them; because the office code is embedded in the office name and identifies the jurisdiction that actually processed the registration, the office is treated as authoritative and State is re-derived from it. A further 220 records assigned a fossil powertrain to Ola Electric or Ather, manufacturers that ship electric vehicles exclusively; all 220 are two-wheelers, consistent with both brands' real product lines.

A third pass addressed powertrain combinations that are impossible in the Indian market rather than internally contradictory: hybrid two-wheelers (55), CNG motorcycles outside Bajaj, whose Freedom 125 is the only production CNG bike (105), petrol tractors (11), electric heavy trucks in a period with negligible e-truck volume (14), and Kinetic Green, an electric-only maker recorded against fossil fuels (38). Because these rest on market knowledge rather than on the file's own contradictions, each rule is named explicitly in the cleaning script and every one of the 8,195 changed cells is written to an audit log keyed by registration number.

What the pipeline deliberately does NOT do is as important as what it does. Registration numbers, dates, years, ages, RTO offices, vehicle categories, sub-types, manufacturer names, raw emission norms and seating capacities are never rewritten, and this is asserted programmatically at the end of every run. An earlier "fully corrected" extract of this dataset was rejected for exactly that reason: it had silently reassigned 805 vehicle sub-types (Sedan to SUV, Moped to Scooter), flipped 170 emission norms between BS4 and BS6, invented 347 fuel changes, and replaced every registration number with a fabricated plate-style identifier --- moving CFAR by roughly six percentage points on the strength of values that were never measured.

== Key derived metrics

Two compound indices translate the raw records into the language of the governing question. Both are recomputed live at whatever grain the user filters to, so they never contradict the data on screen.

*CFAR (Clean-Fuel Adoption Rate)* is the share of registrations on a clean powertrain --- Electric, CNG, or Hybrid --- expressed as a percentage. It isolates genuine market penetration of sustainable powertrains and, for the full dataset, sits at 37.8%.

*FMI (Fleet Modernization Index)* is a deliberately compound compliance test: a vehicle counts as modernized only if it is on a current standard (BS6 or ZEV) _and_ is no more than five years old. Both conditions must hold, so a brand-new electric vehicle is compliant while a modern-standard vehicle that has aged past the five-year line is not. This compounding is what makes FMI (86.2%) a stricter, more honest measure of scrappage exposure than a standards-only rate would be. It also carries a caveat this dashboard states openly: vehicle age in this dataset is exactly 2024 minus the registration year, so the age half of the test mechanically fails every 2018 registration and FMI should not be read as a pure standards metric.

= Visualization Development & Insights (Task 2)

Following Knaflic's _Storytelling with Data_ and the Sringeswara et al. principles, standard, low-cognitive-load encodings were chosen over novel formats. The four mandated views --- registrations by fuel type, by year, by vehicle category, and by emission norm --- are joined by two analytical cross-cuts (OEM strategy and geographic hotspots) that turn the description into an argument.

== Fuel transition over time

*Encoding choice:* a direct-labelled multi-line share chart rather than a stacked area. Stacking gives every band except the bottom a moving baseline, so the thin clean-fuel bands --- exactly the ones the story is about --- would be distorted; putting all five powertrains on a shared zero baseline lets each trajectory read as its own honest slope. A grey-first palette keeps petrol and diesel as context so the clean fuels pop pre-attentively.

*Finding:* there is no powertrain transition in this data. Every fuel ends the period within two percentage points of where it started: diesel +167 bps, petrol +125 bps, electric −5 bps, CNG −118 bps and hybrid −169 bps. Electric holds a flat 26--28% band in all seven years and clean-fuel adoption as a whole oscillates between 36.9% and 40.3% with no direction. The honest headline is therefore a negative one, and the chart title is written to survive it: the structural title names the comparison while the derived subtitle reports that the mix has held roughly flat. An earlier extract of this dataset appeared to show electric gaining +358 bps, but that signal came entirely from 347 fabricated fuel reassignments and disappears once they are removed.

#figure(
  image("figures/fig1_powertrain_share.png", width: 90%),
  caption: [Powertrain share of registrations, 2018--2024. Electric rises fastest; hybrid declines.]
)

#figure(
  table(
    columns: 4,
    stroke: 0.5pt + gray,
    inset: 6pt,
    align: (left, center, center, center),
    [*Powertrain*], [*2018 share*], [*2024 share*], [*Shift (bps)*],
    [Diesel], [24.3%], [25.9%], [+167],
    [Petrol], [35.4%], [36.7%], [+125],
    [Electric], [27.2%], [27.1%], [−5],
    [CNG], [9.7%], [8.5%], [−118],
    [Hybrid], [3.4%], [1.7%], [−169],
  ),
  caption: [Powertrain share shift, 2018 vs. 2024.],
  kind: table,
)

== Registrations by vehicle category

*Finding:* two-wheelers (1,648 registrations, 45%) and cars (1,160, 31%) dominate the fleet, followed by three-wheelers (281), light goods vehicles (269), heavy goods vehicles (228) and an 'other' tail of tractors and cranes (114). Bars share a single hue so the eye compares length rather than colour, category labels are horizontal, and a click drills any bar down into its constituent sub-types.

#figure(
  image("figures/fig2_vehicle_category.png", width: 90%),
  caption: [Registrations by vehicle category; a click drills into vehicle sub-types.]
)

== Emission norm and scrappage exposure

*Finding:* this is where the real transition lives. BS6 (2,255) and zero-emission (992) registrations account for 88% of the fleet, with 449 on BS4 and a residual 4 on BS3. Read across registration years the change is dramatic and abrupt: 27% of 2018 registrations were on a modern standard, 33% in 2019, then 88% in 2020, reaching 100% by 2024. That step is the April 2020 BS6 mandate, and it is the clearest causal signal anywhere in the dataset --- regulation moved the fleet in a single year by more than the market moved powertrains in seven.

#figure(
  image("figures/fig4_modern_standard_share.png", width: 90%),
  caption: [Share of each year's registrations on a modern standard; the BS6 mandate appears as a step change in 2020.]
)

Of the 509 non-compliant vehicles (13.8%), the failures decompose into three independent causes. The subtle case is the 56 age-only failures --- every one a zero-emission vehicle that has simply aged past the five-year line --- which is why the compound FMI is stricter than a standards-only rate. One caveat is stated plainly rather than buried: because vehicle age here is exactly 2024 minus the registration year, the age half of the test fails every 2018 registration mechanically, which is why FMI reads 0% for that cohort.

#figure(
  table(
    columns: 3,
    stroke: 0.5pt + gray,
    inset: 6pt,
    align: (left, center, center),
    [*Failure reason*], [*Vehicles*], [*Share of non-compliant*],
    [Older standard only (age within limit)], [303], [59.5%],
    [Compound: older standard and over age limit], [150], [29.5%],
    [Over 5-year age limit only (all zero-emission)], [56], [11.0%],
    [*Total non-compliant*], [*509*], [*100%*],
  ),
  caption: [Decomposition of non-compliant vehicles by failure reason.],
  kind: table,
)

#figure(
  image("figures/fig5_emission_standard.png", width: 90%),
  caption: [Registrations by emission standard; BS6 and ZEV make up 88% of the fleet.]
)

#figure(
  image("figures/fig6_noncompliant_age_standard.png", width: 70%),
  caption: [Non-compliant vehicles by age and emission standard (n=509); risk concentrates in older BS4 cohorts.]
)

== OEM powertrain strategy

*Encoding choice:* a quadrant bubble scatter of CFAR against FMI, sized by registration volume and split at each axis's mean across manufacturers (CFAR 33.9%, FMI 86.3%). This classifies every manufacturer into one of four strategic postures.

*Finding:* the field splits into 5 Green Pioneers, 9 Compliance Leaders, 3 Clean-Fuel Specialists and 15 Fossil-Dependent brands. The pure-electric marques (Ola Electric, Ather, Kinetic Green) sit at 100% CFAR in the top-right corner, joined by the three-wheeler specialists Piaggio and Atul Auto whose segment has genuinely electrified. Mahindra is the archetypal clean-fuel specialist --- above-average clean-fuel share (40.5%) but the lowest FMI in the field (79.8%), dragged down by ageing stock across the rest of its range. The mass-market two-wheeler brands (TVS, Hero, Royal Enfield) and the truck makers land fossil-dependent: modern, compliant fleets that still sell overwhelmingly fossil powertrains.

#figure(
  image("figures/fig7_oem_quadrant.png", width: 90%),
  caption: [Manufacturers on CFAR vs FMI, sized by volume; dashed lines split each axis at its mean.]
)

#figure(
  table(
    columns: 3,
    stroke: 0.5pt + gray,
    inset: 6pt,
    align: (left, center, left),
    [*Quadrant*], [*OEMs*], [*Representative brands*],
    [Green Pioneers (high CFAR, high FMI)], [5], [Ola Electric, Ather, Piaggio, Kinetic Green],
    [Compliance Leaders (low CFAR, high FMI)], [9], [Honda, Suzuki, MG, Hyundai],
    [Clean-Fuel Specialists (high CFAR, low FMI)], [3], [Mahindra, Bajaj, KTM],
    [Fossil Dependent (low CFAR, low FMI)], [15], [TVS, Tata Motors, Hero, Royal Enfield],
  ),
  caption: [Manufacturer quadrant classification by CFAR vs. FMI.],
  kind: table,
)

A supporting displacement view (@fig8) explains the physical basis of these postures: diesel powers the largest engines (median 2,523 cc), hybrid and CNG cluster mid-range (1,462 cc and 1,197 cc), and petrol's low median (250 cc) reflects the two-wheeler dominance of that fuel. Electric is excluded because it reports 0 cc by definition.

#figure(
  image("figures/fig8_displacement_by_fuel.png", width: 90%),
  caption: [Engine displacement by fuel; boxes span the IQR, whiskers extend to 1.5× IQR.]
) <fig8>

The sub-type view of the same chart is driven by an explicit multiselect rather than an automatic roll-up. An earlier iteration folded every sub-type below a 2% volume share into a single "Other Sub-types" box, but a box plot drawn over a mixture of scooters and trucks describes no real population --- the quartiles it reports belong to nothing. Letting the reader choose which sub-types to compare (defaulting to the eight largest) keeps the axis readable without inventing a meaningless distribution.

== Geographic trajectory and hotspots

*Finding:* clean-fuel adoption is strikingly flat across geography --- every state falls in a narrow 33.6--43.2% band, led by Maharashtra (43.2%), Gujarat and Rajasthan, and trailed by Telangana and Chandigarh. Emission modernization is uniformly high by comparison (FMI 81.1--89.0%). Because the two indices correlate only weakly across states (r ≈ 0.22), the dashboard resists the tempting but false headline that 'cleaner states are also more modern': states modernized under a shared national mandate, while powertrain uptake remained a fragmented local story with no geographic leader pulling away.

#figure(
  image("figures/fig9_state_hotspots.png", width: 90%),
  caption: [Top-8 states by CFAR with the remainder pooled as 'Others'; adoption spans just 33.6--43.2%.]
)

Two features make that flatness legible rather than merely present. A dashed magenta benchmark marks the national CFAR for the current selection --- a pooled rate over every record, not an average of the state rates --- so each bar reads immediately as above or below the national line rather than as an isolated number. A Top-N control then sets how many rows are shown (5, 8, 10 or all), with an optional pooled "Others" row; the leaderboard can also be re-ranked by RTO office, where the tail is left un-pooled by default because summing 50 small offices produces a single bar that dwarfs every real hotspot.

= Dashboard Design & Gestalt Framework (Task 3)

The application opens on four accented KPI cards --- Total Registrations, year-on-year delta, CFAR (37.8%), and FMI (86.2%) --- above three topic tabs. The card accents are themselves part of the colour contract: registration volume is neutral grey context, CFAR carries the Electric hero blue, FMI the CNG sky blue, and the non-compliant share the burnt-red exception colour, so the palette means the same thing in a metric card as it does in a chart. A single global sidebar cross-filters every chart at once: a year range or exact-date window, a State-to-RTO-office hierarchy, a Vehicle-Category-to-Sub-Type hierarchy, manufacturer and fuel selectors, and a toggle to exclude any records failing a data-quality check.

Selection and drill-down are native throughout. On the fuel-transition tab the trend line drills Year → Quarter → Month, and clicking a fuel in the legend cross-filters both the volume and share views. On the OEM tab, clicking a manufacturer bubble isolates it in the fuel-mix breakdown below, and shift-clicking adds more to compare several at once. On the category chart, clicking a bar drills into its sub-types. This satisfies the brief's requirement for drill-down and selection while keeping a single source of truth in session state.

== Title strategy

Because every view is filterable, a hardcoded claim in a chart title is a graphical-integrity risk: a title asserting "clean fuel is rising" becomes false the moment a user filters to a state where it fell --- and in this dataset it would be false at the national level too. The dashboard therefore separates the two jobs. Each chart carries a structural title that names the comparison it is engineered to show and stays true under any filter --- for example "Powertrain Market Share Transition Over Time", "Manufacturer Alignment: Clean-Fuel Adoption vs. Fleet Modernization", or "Scrappage Risk Density: Vehicle Age vs. Emission Standard". Any claim about what the data actually does is demoted to a subtitle that is derived at run time from the filtered rows, so the share chart reports the real movement in the current selection rather than a fixed sentence. Titles that name a dimension the user can change are themselves dynamic: the hotspots leaderboard reads "by State" or "by RTO Office" according to the active ranking.

== Application of Gestalt principles

- *Proximity:* charts, their controls, and their summary statistics are grouped into clear split-pane containers that signal functional relationships.
- *Similarity:* one unified fuel colour map governs every chart across all three tabs, so a colour always means the same powertrain.
- *Enclosure & Closure:* heavy borders, gridlines, and drop shadows are removed; implied white-space boundaries and endpoint labels define structure without clutter.
- *Continuity:* all labels are horizontal, and long category names trigger a switch to horizontal bars rather than rotated text --- rotation is known to slow reading by roughly 52--205%.
- *Connection:* sequential time trends use continuous lines rather than isolated points, binding each series into a single readable path.

== Colour system --- "colour as a contract"

The palette is a deliberate greyscale baseline paired with single-purpose accents. Internal-combustion fuels are muted greys so they recede as context; each clean powertrain owns one saturated hue; and a single burnt-red is reserved exclusively for exceptions and compliance failures. Because the map is defined once in `theme.py` and imported everywhere, no chart can quietly redefine what a colour means.

#figure(
  table(
    columns: 3,
    stroke: 0.5pt + gray,
    inset: 6pt,
    align: (left, center, left),
    [*Palette element*], [*Hex*], [*Applied context*],
    [Muted grey (base)], [\#6C757D / \#ADB5BD], [Diesel, petrol (ICE); background categories],
    [Hero blue], [\#1F6FB2], [Electric --- the primary focus series],
    [Safety orange], [\#E08214], [Hybrid powertrain],
    [Sky blue], [\#9CC3DE], [CNG powertrain],
    [Burnt red], [\#C0392B], [Non-compliance, failures, exceptions],
    [Vivid magenta], [\#F72585], [Benchmark / reference lines only],
    [Ink / slate], [\#334155], [In-chart text, trend lines, medians],
  ),
  caption: [Colour palette and its applied context.],
  kind: table,
)

The benchmark magenta earns its place by sitting deliberately outside the fuel palette --- it is neither a grey, a blue nor an orange --- so a reference line can never be misread as a powertrain series. Any caption describing such a line is set in the same magenta, binding the sentence to the mark it explains by similarity rather than by position alone.

= Visual Auditing & Intellectual Honesty

== Chart-specification audit

Every Altair specification is held to a small set of non-negotiable rules. There are no pie or donut charts --- arc marks are prohibited, and relative proportions are always shown on a common horizontal baseline (bars, or 100% stacked bars). Bar charts enforce a true zero baseline so relative magnitudes cannot be visually exaggerated. There are no 3D encodings and no secondary axes, both of which introduce scale ambiguity. Numeric axes are formatted as plain grouped numbers ("1,000") rather than Vega's default scientific notation, and every chart sizes responsively to its container.

== Principles of intellectual honesty

Several safeguards keep the dashboard from over-claiming. Titles are split so that the fixed part states only the comparison being made, while any factual claim is derived from the filtered rows --- the app never asserts "clean fuel is rising" while showing a state where it fell. Share movements are stated in percentage points and basis points, never as inflated percentage-change figures. Correlation and trend statistics are guarded --- suppressed when a filtered subset holds too few points to support them. Aggregated rows such as "Others" and "Other RTO Jurisdictions" are labelled as pooled buckets and computed as true weighted rates, never as averages of rates, and they are excluded from 'leader' highlighting so a bucket can never masquerade as a hotspot. Where pooling would actively mislead, it is switched off by default rather than left on for tidiness.

The most consequential honesty decision in this project was made upstream of any chart. A supplied "fully corrected" extract would have produced a far more attractive story --- a clean +358 bps electric surge --- but comparing it against the original raw file showed the surge was manufactured: 805 vehicle sub-types reassigned, 170 emission norms flipped, 347 fuel types invented and every registration number replaced. That extract was rejected in favour of a faithful one plus a documented, auditable cleaning script, at the cost of the headline. The resulting finding is duller and true: the powertrain mix did not move.

Charts also decline to draw themselves when the data cannot support them. The RTO error-rate ranking is a case in point: with a fully clean dataset every bar would be zero-length, producing an empty axis beside a column of office names that reads as a broken chart rather than as the good news it is. In that state the visual is suppressed entirely and replaced by a plain statement that all 3,700 records pass all six integrity checks, with the chart returning automatically the moment any record fails. In the same spirit, the trend lines mark every measured period with a bullet, so the straight segments between them are visibly interpolation rather than continuous observation.

= References & Framework Acknowledgments

- Knaflic, C. N. (2015). _Storytelling with Data: A Data Visualization Guide for Business Professionals._ Wiley.
- Sringeswara, S., Tiwari, P., & Kumar, U. D. _Data Visualization --- Storytelling Using Data._
- NITI Aayog (2023). _Towards Decarbonising Transport: A Stocktake on Sectoral Ambition in the G20._
- Storytelling with Data --- #link("https://www.storytellingwithdata.com/")
- Provided synthesized VAHAN RTO dataset (2018--2024, 13 states/UTs).
