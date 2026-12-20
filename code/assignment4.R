# ==============================================================================
# ECO346: Data Visualization Techniques for Economists
# Assignment 4 — Fall 2026 (Section A)
# Student: FA24-BED-041 | Focus district k = 41
# ==============================================================================

library(sf)
library(dplyr)
library(readr)
library(ggplot2)
library(scales)
library(patchwork)
library(classInt)

if (!dir.exists("figures")) dir.create("figures")

# --- 1. LOAD DATA DIRECTLY FROM COURSE REPOSITORY ---
base_url <- "https://raw.githubusercontent.com/rafi-amiruddin/DVTE/main/data/"

pak_map <- st_read(paste0(base_url, "geo/pak_districts_pslm2019.gpkg"), quiet = TRUE)
hh      <- read_csv(paste0(base_url, "pslm_hh_subset.csv"), show_col_types = FALSE)
dcodes  <- read_csv(paste0(base_url, "geo/pslm2019_district_codes.csv"), show_col_types = FALSE)

# Quick column check in case of naming variations
cat("Map columns:", paste(names(pak_map), collapse = ", "), "\n")
cat("HH columns :", paste(names(hh), collapse = ", "), "\n")
cat("Codes cols :", paste(names(dcodes), collapse = ", "), "\n")

# Focus district (FA24-BED-041 => k = 41)
k <- ((41 - 1) %% 126) + 1
focus_code_row <- dcodes[k, ]
cat("\n=== FOCUS DISTRICT (k =", k, ") ===\n")
print(focus_code_row)

# ==============================================================================
# QUESTION 1: District shares and the join
# ==============================================================================
hh_valid <- hh %>% filter(!is.na(fies_raw))

dist_stats <- hh_valid %>%
  mutate(food_insecure = as.numeric(fies_raw >= 4)) %>%
  group_by(dist_code) %>%
  summarise(
    n_hh = n(),
    fi_share = 100 * weighted.mean(food_insecure, hhweight, na.rm = TRUE),
    .groups = "drop"
  )

map_q1 <- pak_map %>%
  left_join(dist_stats, by = "dist_code")

n_matched <- sum(!is.na(map_q1$fi_share))
n_under50 <- sum(dist_stats$n_hh < 50, na.rm = TRUE)

cat("\n=== Q1 RESULTS ===\n")
cat("Districts in hh_valid:", nrow(dist_stats), "\n")
cat("Map units receiving a value:", n_matched, "out of", nrow(pak_map), "\n")
cat("Districts with fewer than 50 households:", n_under50, "\n")
cat("Districts < 50 HH list:\n")
print(dist_stats %>% filter(n_hh < 50) %>% arrange(n_hh))

# ==============================================================================
# QUESTION 2: Two classifications, two stories (Quantile vs Fisher-Jenks)
# ==============================================================================
vals <- map_q1$fi_share[!is.na(map_q1$fi_share)]

q_breaks <- classIntervals(vals, n = 5, style = "quantile")$brks
f_breaks <- classIntervals(vals, n = 5, style = "fisher")$brks

cat("\n=== Q2 BREAK VALUES ===\n")
cat("Quantile breaks    :", paste(round(q_breaks, 2), collapse = " | "), "\n")
cat("Fisher-Jenks breaks:", paste(round(f_breaks, 2), collapse = " | "), "\n")

map_q2 <- map_q1 %>%
  mutate(
    q_class = cut(fi_share, breaks = q_breaks, include.lowest = TRUE, labels = FALSE),
    f_class = cut(fi_share, breaks = f_breaks, include.lowest = TRUE, labels = FALSE),
    q_label = cut(fi_share, breaks = q_breaks, include.lowest = TRUE, dig.lab = 4),
    f_label = cut(fi_share, breaks = f_breaks, include.lowest = TRUE, dig.lab = 4),
    low_n   = !is.na(n_hh) & n_hh < 50
  )

# Centroids to mark districts with < 50 households
low_n_pts <- map_q2 %>%
  filter(low_n) %>%
  st_point_on_surface()

pal5 <- c("#fef0d9", "#fdcc8a", "#fc8d59", "#e34a33", "#b30000")
proj_text <- st_crs(pak_map)$Name
if (is.na(proj_text) || proj_text == "") proj_text <- paste0("EPSG:", st_crs(pak_map)$epsg)

p_quant <- ggplot(map_q2) +
  geom_sf(aes(fill = factor(q_class)), color = "white", linewidth = 0.15) +
  geom_sf(data = low_n_pts, shape = 21, fill = "black", color = "white", size = 1.6) +
  scale_fill_manual(
    values = setNames(pal5, 1:5),
    na.value = "grey75",
    labels = c(levels(map_q2$q_label), "Not surveyed"),
    name = "Food insecure (%)"
  ) +
  labs(title = "Quantile Breaks (5 classes)") +
  theme_minimal(base_size = 9) +
  theme(axis.text = element_blank(), axis.ticks = element_blank(), legend.position = "bottom")

p_fisher <- ggplot(map_q2) +
  geom_sf(aes(fill = factor(f_class)), color = "white", linewidth = 0.15) +
  geom_sf(data = low_n_pts, shape = 21, fill = "black", color = "white", size = 1.6) +
  scale_fill_manual(
    values = setNames(pal5, 1:5),
    na.value = "grey75",
    labels = c(levels(map_q2$f_label), "Not surveyed"),
    name = "Food insecure (%)"
  ) +
  labs(title = "Fisher-Jenks Breaks (5 classes)") +
  theme_minimal(base_size = 9) +
  theme(axis.text = element_blank(), axis.ticks = element_blank(), legend.position = "bottom")

p_q2 <- (p_quant | p_fisher) +
  plot_annotation(
    title = "District Food Insecurity in Pakistan (FIES >= 4), PSLM 2019–20",
    subtitle = paste0("Source: PSLM 2019–20 | Projection: ", proj_text,
                      " | Black dot = n < 50 HH | Gray = Not surveyed"),
    theme = theme(plot.title = element_text(face = "bold", size = 12))
  )

ggsave("figures/q2_quantile_vs_jenks.svg", plot = p_q2, width = 12, height = 6)

# ==============================================================================
# QUESTION 3: Province against district
# ==============================================================================
prov_stats <- hh_valid %>%
  mutate(
    food_insecure = as.numeric(fies_raw >= 4),
    prov_group = if_else(grepl("islamabad|ict", as.character(pslm_prov), ignore.case = TRUE),
                         "Punjab", as.character(pslm_prov))
  ) %>%
  group_by(prov_group) %>%
  summarise(
    n_hh_prov = n(),
    prov_fi_share = 100 * weighted.mean(food_insecure, hhweight, na.rm = TRUE),
    .groups = "drop"
  )

cat("\n=== Q3 PROVINCE SHARES (%) ===\n")
print(prov_stats %>% mutate(prov_fi_share = round(prov_fi_share, 1)))

# Build province geometries by unioning district map on pslm_prov
map_q3_dist <- map_q1 %>%
  mutate(
    prov_group = if_else(grepl("islamabad|ict", as.character(pslm_prov), ignore.case = TRUE),
                         "Punjab", as.character(pslm_prov))
  )

map_q3_prov <- map_q3_dist %>%
  filter(!is.na(fi_share)) %>%
  group_by(prov_group) %>%
  summarise(geom = st_union(geom), .groups = "drop") %>%
  left_join(prov_stats, by = "prov_group")

common_max <- max(c(map_q3_dist$fi_share, map_q3_prov$prov_fi_share), na.rm = TRUE)

p_prov <- ggplot() +
  geom_sf(data = map_q3_dist, fill = "grey75", color = NA) +
  geom_sf(data = map_q3_prov, aes(fill = prov_fi_share), color = "white", linewidth = 0.4) +
  scale_fill_distiller(palette = "YlOrRd", direction = 1, limits = c(0, common_max),
                       na.value = "grey75", name = "Food insecure (%)",
                       labels = label_number(suffix = "%")) +
  labs(title = "Province Averages") +
  theme_minimal(base_size = 9) +
  theme(axis.text = element_blank(), axis.ticks = element_blank(), legend.position = "bottom")

p_dist <- ggplot(map_q3_dist) +
  geom_sf(aes(fill = fi_share), color = "white", linewidth = 0.12) +
  scale_fill_distiller(palette = "YlOrRd", direction = 1, limits = c(0, common_max),
                       na.value = "grey75", name = "Food insecure (%)",
                       labels = label_number(suffix = "%")) +
  labs(title = "District Shares") +
  theme_minimal(base_size = 9) +
  theme(axis.text = element_blank(), axis.ticks = element_blank(), legend.position = "bottom")

p_q3 <- (p_prov | p_dist) +
  plot_layout(guides = "collect") +
  plot_annotation(
    title = "Province vs District Food Insecurity (FIES >= 4), PSLM 2019–20",
    subtitle = paste0("Common continuous scale | Source: PSLM 2019–20 | Projection: ", proj_text,
                      " | Gray = Not surveyed"),
    theme = theme(plot.title = element_text(face = "bold", size = 12))
  ) & theme(legend.position = "bottom", legend.key.width = unit(1.8, "cm"))

ggsave("figures/q3_province_vs_district.svg", plot = p_q3, width = 12, height = 6)

# Check extreme districts vs their province average
cat("\n=== Q3 EXTREME DISTRICTS (Top 5 & Bottom 5) ===\n")
map_df <- map_q2 %>% st_drop_geometry() %>% filter(!is.na(fi_share))
print(map_df %>% arrange(desc(fi_share)) %>% select(dist_code, fi_share, n_hh) %>% head(5))
print(map_df %>% arrange(fi_share) %>% select(dist_code, fi_share, n_hh) %>% head(5))

# ==============================================================================
# QUESTION 4: Focus district (k = 41)
# ==============================================================================
focus_dist_code <- focus_code_row$dist_code[1]
cat("\n=== Q4 FOCUS DISTRICT DETAILS ===\n")
print(map_q2 %>% st_drop_geometry() %>%
        filter(dist_code == focus_dist_code) %>%
        select(dist_code, fi_share, n_hh, q_class, f_class))

# ==============================================================================
# QUESTION 5: Redesign (Ranked Dot/Lollipop Plot showing Exact Values + Sample Size)
# ==============================================================================
q5_df <- map_q2 %>%
  st_drop_geometry() %>%
  filter(!is.na(fi_share)) %>%
  mutate(
    label_name = if ("district" %in% names(.)) as.character(district) else paste("Dist", dist_code),
    reliability = if_else(n_hh < 50, "Small sample (n < 50)", "n >= 50 HH")
  ) %>%
  arrange(fi_share) %>%
  mutate(rank_id = row_number())

p_q5 <- ggplot(q5_df, aes(x = fi_share, y = reorder(label_name, fi_share))) +
  geom_segment(aes(x = 0, xend = fi_share, yend = label_name),
               color = "grey82", linewidth = 0.25) +
  geom_point(aes(color = reliability, size = n_hh), alpha = 0.85) +
  scale_color_manual(values = c("n >= 50 HH" = "#b30000", "Small sample (n < 50)" = "#2b8cbe"),
                     name = "Sample size") +
  scale_size_continuous(range = c(0.8, 3.8), name = "Households (n)") +
  scale_x_continuous(labels = label_number(suffix = "%")) +
  labs(
    title = "District Food Insecurity Ranked by Rate & Sample Size (PSLM 2019–20)",
    subtitle = "FIES >= 4 | Survey-weighted shares | Dot size shows households sampled; blue flags n < 50",
    x = "Food-insecure households (%)",
    y = NULL,
    caption = "Source: PSLM 2019–20 | Non-map redesign fixing quantile masking & small-sample distortion"
  ) +
  theme_minimal(base_size = 9) +
  theme(
    axis.text.y = element_text(size = 4.2),
    legend.position = "bottom",
    panel.grid.major.y = element_blank()
  )

ggsave("figures/q5_redesign_ranked.svg", plot = p_q5, width = 9, height = 14)

cat("\nALL DONE! Console output yahan paste kar dein.\n")