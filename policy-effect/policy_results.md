# Travel policy


## Question
After a policy signal, when does the effect appear, how large is it , and does it last?

## Literature review

1. **Difference-in-differences (DiD)** - Change in affected units minus change in unaffected units
*Source* - [Abadie et al. 2025](https://economics.mit.edu/sites/default/files/2025-12/w34550.pdf)

2. **Event study** - DiD estimated for each period, showing when the effect starts, peaks and fades
*Source* - [Freyaldenhoven et al.](https://conference.nber.org/confer/2023/SI2023/ML/plotting.pdf) 

3. **TWFE problem** - The classic event-study regression is biased when treatment timing is staggered and effects differ across units
*Source* - [Sun & Abraham](https://arxiv.org/pdf/1804.05785); [Borusyak et al.](https://arxiv.org/pdf/2108.12419.pdf)

4. **Callaway-Sant'Anna** - Compare each treated group only with clean controls, then average
*Source* - Callaway & Sant'Anna 2021

5. **Pre-trend check** - Estimates before the policy should be ≈0. Supports the design but does not prove it
*Source* - [Shapiro, NBER notes](https://shapiro.scholars.harvard.edu/resource/eventstudynberpdf)

6. **Synthetic control** - A weighted mix of controls stands in for a single treated unit
*Source* - [Abadie 2021](https://conference.nber.org/confer/2021/SI2021/Abadie_2021.pdf)

7. **Synthetic DiD** - DiD with weighted control units and periods
*Source* - [IZA dp18336](https://docs.iza.org/dp18336.pdf)

8. **Interrupted time series** - A break in one series, with no control group. Lags must be set at the design stage
*Source* - [BMC Med Res Methodol](https://pmc.ncbi.nlm.nih.gov/articles/PMC9429656)

9. **Natural experiment** - A change unrelated to the outcome, used as if random
*Source* - [SDSU CHEPS](https://cheps.sdsu.edu/_resources/docs/working-papers/cheps-wp-20251202.pdf); [IZA dp13730](https://repec.iza.org/dp13730.pdf)

10. **Instrumental variable** - Isolate the part of a variable driven by policy
*Source* - [IZA dp15184](https://docs.iza.org/dp15184.pdf)

11. **Pre-specified lag** - Choosing the lag after seeing the data is p-hacking
*Source* - [COVID policy evaluation guide](https://arxiv.org/pdf/2009.01940)


## Choosing Callaway-Sant'Anna

| Data feature | Consequence |
|---|---|
| 150+ nationalities × 50 months | DiD/event study is feasible |
| Timing is the question | Estimate every month (event study) |
| Two bans at different dates | Callaway-Sant'Anna, not TWFE |
| Most countries never banned | Clean never treated controls |
| Public signal months before each ban | Base period placed before the signal |

**Not chosen:**
- **Interrupted time series:** has no control group, so global shocks in 2025 would be counted as ban effects.
- **Synthetic control:** built for one treated unit. Each ban has 19 countries.
- **IV/natural experiment:** the proclamation itself assigns treatment.

## Method

1. **Bans and countries**

| Ban | Countries | Signal | In force |
|---|---|---|---|
| June 2025 | Afghanistan, Burma, Chad, Rep. of Congo, Equatorial Guinea, Eritrea, Haiti, Iran, Libya, Somalia, Sudan, Yemen; *partial:* Burundi, Cuba, Laos, Sierra Leone, Togo, Turkmenistan, Venezuela | Jan 2025: EO 14161 ordered the country list | Jun 9, 2025 |
| January 2026 | Burkina Faso, Mali, Niger, South Sudan, Syria; *partial:* Angola, Antigua & Barbuda, Benin, Côte d'Ivoire, Dominica, Gabon, The Gambia, Malawi, Mauritania, Nigeria, Senegal, Tanzania, Zambia, Zimbabwe | Jun 2025: State cable warned 36 countries ([NAFSA](https://www.nafsa.org/regulatory-information/possible-expansion-travel-ban)) | Jan 1, 2026 |

    - Turkmenistan's F-1 suspension was lifted in Jan 2026, so its 2026 months are dropped.

2. **Controls and sample:**

   - Controls: 140 never banned nationalities. 
   - Excluded: China (own May 2025 policy) and rows that aren't nationalities.
   - Sample: countries with ≥12 F-1 visas in 2024. Tonga is dropped, leaving 19 countries per ban.

3. **Outcome:** $y_{it} = \log(1+\text{F1}_{it})$ minus the country's 2023-24 average for the same month. This removes each country's size and seasonal pattern.

4. **Base period:** the 12 months before the signal.

5. **Effect for each month:**

$$\text{Effect}_t = \text{mean}_{\text{banned}}\big(y_{it} - \bar y_{i,\text{base}}\big) - \text{mean}_{\text{controls}}\big(y_{jt} - \bar y_{j,\text{base}}\big), \quad \text{reported as } e^{\text{Effect}}-1$$

6. **Onset rule:** the first month from the signal on where the interval stays below zero for two months in a row.

7. **Expected visas (Figure 1):** the banned group's usual seasonal pattern × its level in the base period × the change in controls since the base period.
8. **Robustness (Figure 2):** repeat using only countries with ≥60 F-1 visas in 2024 (15 + 18 banned, 125 controls).

## Results

![Figure 1](figures/policy_fig1_actual_vs_expected.png)

| | June 2025 ban | January 2026 ban |
|---|---|---|
| Onset | **Jan 2025**: 5 months before the ban | **Jul 2025**: 6 months before the ban |
| Signal to ban | -28% to -49% / month | -41% to -62% / month |
| After the ban | -76% (part month), then -83% to -95% | -91%, -82% |
| Recovery | None by Feb 2026 | 2 months observed |
| Visas, signal to ban | 1,251 vs 2,644 expected (-53%) | 2,521 vs 4,450 expected (-43%), Jul-Dec |
| Visas, after the ban | 103 vs 4,818 expected (-98%) | 5 vs 667 expected (-99%) |

The drop after the ban is mechanical, because consulates stop issuing. The timing finding is that about half of expected visas were lost **between the signal and the ban**.


![Figure 2](figures/policy_fig2_robustness.png)

| Check | Result |
|---|---|
| Months before the base period, January 2026 ban (2023 on) | 0 of 17 significant |
| Months before the base period, June 2025 ban (2023 on) | 8 of 12 significant, all in 2023. 2024 is flat |
| Larger senders only | Same onset months, effects within a few points |


### Notes:

- **Data:** monthly F-1 issuances by nationality, Jan 2022 - Feb 2026 (latest published)
- The June 2025 group was already declining relative to controls during 2023, so its pre-ban drop may be overstated.
- The data cannot separate fewer applications from more refusals.
- Other 2025 measures (vetting, interview-location rule) overlap. The controls remove only their average effect.
- The January 2026 ban has 2 months of data after it took effect.