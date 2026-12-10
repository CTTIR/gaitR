#' Interactive gait analysis app
#'
#' Opens a 'Shiny' app that runs the gaitR processing chain without code:
#' load a trial (open example data, a simulated trial or your own file), set
#' gap filling, filtering and event detection, and inspect the events, the
#' curves over the gait cycle against a normative band, the spatiotemporal
#' parameters, stick figures and the filter residual analysis. Results can
#' be downloaded as CSV or C3D files together with an R script that
#' reproduces the analysis.
#'
#' The app needs the packages `shiny` and `bslib` (>= 0.6.0), which are only
#' suggested by gaitR. It runs on this computer only by default (`host =
#' "127.0.0.1"`): uploaded files stay in a temporary folder of the R session
#' and nothing is sent elsewhere. Known C3D identifier fields are removed
#' on reading, as with [gait_read_c3d()]. Review custom metadata and free text
#' before sharing exports; pseudonymisation does not guarantee anonymous data.
#'
#' @param trial Optional `gait_trial` to open with.
#' @param host Host to bind. The default makes the app reachable from this
#'   computer only.
#' @param port Port, or `NULL` to let 'Shiny' choose.
#' @param launch.browser Open a browser window.
#' @param max_upload_mb Largest file that can be uploaded, in MB.
#' @return Invisible `NULL`; called for the app.
#' @export
#' @examplesIf interactive()
#' gait_app()
#' gait_app(vancriekinge_trials$stroke_1)
gait_app <- function(trial = NULL, host = "127.0.0.1", port = NULL,
                     launch.browser = interactive(), max_upload_mb = 200) {
  .check_app_packages()
  if (!is.null(trial)) validate_gait_trial(trial)
  app <- gait_app_object(trial)
  old <- options(shiny.maxRequestSize = max_upload_mb * 1024^2)
  on.exit(options(old), add = TRUE)
  shiny::runApp(app, host = host, port = port, launch.browser = launch.browser)
  invisible(NULL)
}

#' @rdname gait_app
#' @return `gait_app_object()`: a 'Shiny' app object, for example for
#'   deployment or testing with 'shinytest2'.
#' @export
gait_app_object <- function(trial = NULL) {
  .check_app_packages()
  shiny::addResourcePath("gaitr-www", system.file("app", "www", package = "gaitR"))
  shiny::shinyApp(ui = .app_ui(), server = .app_server(trial))
}

# Bundled datasets (lazy data) from inside the package.
.gait_data <- function(name) getExportedValue("gaitR", name)

.check_app_packages <- function() {
  need <- c("shiny", "bslib")
  ok <- vapply(need, requireNamespace, logical(1), quietly = TRUE)
  if (ok[["bslib"]] && utils::packageVersion("bslib") < "0.6.0") ok[["bslib"]] <- FALSE
  if (!all(ok)) {
    cli::cli_abort(c("The gaitR app needs {.pkg {need[!ok]}} (bslib >= 0.6.0).",
                     i = "Install with {.code install.packages(c(\"shiny\", \"bslib\"))}."))
  }
  invisible(TRUE)
}

# ---- theme --------------------------------------------------------------------

.app_theme <- function() {
  tok <- .tokens()
  bslib::bs_theme(
    version = 5,
    bg = tok[["light.page"]], fg = tok[["light.text"]],
    primary = tok[["topic.gait"]], secondary = "#5F6B73",
    info = tok[["topic.spectral"]],
    # system fonts only: the app works offline and ships no font files
    base_font = bslib::font_collection("Inter", "Segoe UI", "Helvetica Neue", "Arial",
                                       "sans-serif"),
    code_font = bslib::font_collection("JetBrains Mono", "SFMono-Regular", "Menlo",
                                       "Consolas", "monospace"),
    "border-radius" = "0.3rem"
  )
}

.app_css <- function() {
  tok <- .tokens()
  css <- sprintf("
:root { --gait: %s; --gait-right: %s; --gait-border: %s; }
.navbar { border-bottom: 3px solid var(--gait); }
.navbar-brand { font-family: var(--bs-font-monospace); font-weight: 700; letter-spacing: -0.02em;
  display: flex; align-items: center; gap: .5rem; }
.navbar-brand img { height: 30px; }
.gait-note { color: #5F6B73; font-size: .85rem; }
.gait-source { font-size: .8rem; color: #5F6B73; border-left: 3px solid var(--gait);
  padding-left: .5rem; margin-top: .5rem; }
.bslib-value-box .value-box-title { font-size: .8rem; }
.bslib-value-box .value-box-value { font-size: 1.45rem; }
.card-header { font-weight: 600; }
table.table { font-size: .85rem; }
#st_summary td + td, #st_summary th + th { white-space: nowrap; }
pre, code { font-variant-ligatures: none; font-feature-settings: 'liga' 0, 'calt' 0; }
#trial_print { white-space: pre-wrap; word-break: break-word; font-size: .8rem; }
.shiny-output-error-validation { color: #5F6B73; font-style: italic; }
.bslib-sidebar-layout { --bslib-page-main-min-width: 0px; }
:focus-visible { outline: 2px solid var(--gait); outline-offset: 2px; }
", tok[["topic.gait"]], tok[["topic.spectral"]], tok[["light.border"]])
  shiny::tags$style(shiny::HTML(css))
}

# ---- UI -----------------------------------------------------------------------

.app_sidebar <- function() {
  bslib::sidebar(
    width = 310,
    bslib::accordion(
      multiple = TRUE, open = c("Data", "Events"),
      bslib::accordion_panel(
        "Data",
        shiny::selectInput("source", NULL, c(
          "Example: able-bodied adult" = "healthy",
          "Example: after stroke" = "stroke",
          "Simulated trial" = "sim",
          "Upload a file" = "upload")),
        shiny::conditionalPanel(
          "input.source == 'healthy' || input.source == 'stroke'",
          shiny::radioButtons("example_trial", "Trial", c("1" = 1, "2" = 2, "3" = 3),
                              inline = TRUE),
          shiny::div(class = "gait-source",
                     "Van Criekinge et al. (2023), Sci Data 10:852; CC0. Vicon, Plug-in Gait.")),
        shiny::conditionalPanel(
          "input.source == 'sim'",
          shiny::sliderInput("sim_speed", "Speed (m/s)", 0.4, 2, 1.3, 0.05),
          shiny::sliderInput("sim_cadence", "Cadence (steps/min)", 60, 140, 110, 1),
          shiny::sliderInput("sim_asym", "Stance asymmetry", 0, 0.3, 0, 0.01),
          shiny::sliderInput("sim_noise", "Marker noise (mm)", 0, 5, 1, 0.5),
          shiny::numericInput("sim_seed", "Random seed", 1, 1, 1e6, 1)),
        shiny::conditionalPanel(
          "input.source == 'upload'",
          shiny::fileInput("upload", NULL,
                           accept = c(".c3d", ".csv", ".trc", ".mot", ".sto", ".txt"),
                           placeholder = "C3D, Nexus CSV, TRC, MOT, keypoints"),
          shiny::numericInput("kp_rate", "Frame rate of keypoint files (Hz)", 30, 1, 1000),
          shiny::fileInput("marker_upload", "Optional marker trial for MOT/STO signals",
                           accept = c(".trc", ".c3d"), placeholder = "TRC or C3D on the same clock"),
          shiny::p(class = "gait-note",
                   "MOT/STO signals can be inspected alone. Attach a compatible marker trial for events and cycles.",
                   "Files stay on this computer; known C3D identifier fields are removed."))
      ),
      bslib::accordion_panel(
        "Processing",
        shiny::sliderInput("max_gap", "Fill gaps up to (frames)", 0, 50, 10, 1),
        shiny::radioButtons("filter_mode", "Low-pass filter",
                            c("Residual analysis" = "auto", "Fixed" = "fixed", "None" = "none"),
                            inline = TRUE),
        shiny::conditionalPanel("input.filter_mode == 'fixed'",
                                shiny::sliderInput("cutoff", "Cut-off (Hz)", 1, 20, 6, 0.5))
      ),
      bslib::accordion_panel(
        "Events",
        shiny::selectInput("method", "Detection method", c(
          "Heel velocity (default)" = "velocity", "Zeni (coordinates)" = "zeni",
          "O'Connor (foot velocity)" = "oconnor", "Frontal (2D video)" = "frontal")),
        shiny::checkboxInput("use_fp", "Also derive events from force plates", TRUE),
        shiny::selectInput("cycle_source", "Cycles from", c(
          "Detected events" = "algorithm", "Events in the file" = "file",
          "Force plates" = "forceplate"))
      )
    )
  )
}

.app_ui <- function() {
  brand <- shiny::span(
    shiny::tags$img(src = "gaitr-www/gaitR-icon.png", alt = ""), "gaitR")
  bslib::page_navbar(
    title = brand, window_title = "gaitR", theme = .app_theme(), fillable = FALSE,
    header = .app_css(),
    sidebar = .app_sidebar(),
    bslib::nav_panel(
      "Overview",
      shiny::uiOutput("boxes"),
      shiny::textOutput("capabilities"),
      bslib::layout_columns(
        col_widths = c(7, 5),
        bslib::card(bslib::card_header("Heel trajectories and events"),
                    shiny::plotOutput("overview_events", height = "330px")),
        bslib::card(bslib::card_header("Trial"),
                    shiny::verbatimTextOutput("trial_print"),
                    shiny::tableOutput("history"))
      )
    ),
    bslib::nav_panel(
      "Signals",
      bslib::card(bslib::card_header("Scalar signals on the recording clock"),
                  shiny::plotOutput("signals_plot", height = "500px"),
                  shiny::p(class = "gait-note",
                           "Unnormalised signals remain available without markers or detected gait cycles."),
                  shiny::downloadButton("dl_signals", "Signal samples (CSV)"))
    ),
    bslib::nav_panel(
      "Events",
      bslib::card(bslib::card_header("Events on the heel trajectories"),
                  shiny::plotOutput("events_plot", height = "420px"),
                  shiny::p(class = "gait-note",
                           "Circles: foot strike, triangles: foot off, from the detection method.",
                           "Ticks below: events from the file and the force plates.")),
      bslib::layout_columns(
        col_widths = c(6, 6),
        bslib::card(bslib::card_header("Detected vs reference events"),
                    shiny::selectInput("compare_ref", "Reference", c(
                      "Force plates" = "forceplate", "Events in the file" = "file")),
                    shiny::tableOutput("compare_summary"),
                    shiny::p(class = "gait-note",
                             "Bias and error in ms; positive means detected after the reference.")),
        bslib::card(bslib::card_header("All events"), shiny::tableOutput("events_table"))
      )
    ),
    bslib::nav_panel(
      "Gait curves",
      bslib::layout_columns(
        col_widths = c(3, 9),
        bslib::card(
          shiny::selectizeInput("variables", "Variables", choices = NULL, multiple = TRUE),
          shiny::radioButtons("component", "Plane / component",
                              c("Sagittal (x)" = "x", "Frontal (y)" = "y",
                                "Transverse (z)" = "z"), selected = "x"),
          shiny::checkboxInput("show_ref", "Normative band (138 able-bodied adults)", TRUE),
          shiny::checkboxInput("show_band", "Variability (mean \u00b1 SD)", TRUE),
          shiny::checkboxInput("show_cycles", "Single cycles", FALSE),
          shiny::p(class = "gait-note",
                   "Normative band: mean \u00b1 SD of Van Criekinge et al. (2023), Plug-in Gait.")),
        bslib::card(bslib::card_header("Over the gait cycle"),
                    shiny::plotOutput("curves", height = "520px"))
      ),
      bslib::card(bslib::card_header("Gait Profile Score against the normative band"),
                  shiny::tableOutput("gps"),
                  shiny::downloadButton("dl_gps", "Profile scores (CSV)"),
                  shiny::p(class = "gait-note",
                           "Root mean square deviation from the normative mean, in degrees",
                           "(Baker et al. 2009). Values depend on the reference."))
    ),
    bslib::nav_panel(
      "Spatiotemporal",
      bslib::layout_columns(
        col_widths = c(5, 7),
        bslib::card(bslib::card_header("Summary per side"), shiny::tableOutput("st_summary")),
        bslib::card(bslib::card_header("Per cycle"), shiny::plotOutput("st_plot", height = "460px"))
      )
    ),
    bslib::nav_panel(
      "Stick figure",
      bslib::layout_columns(
        col_widths = c(3, 9),
        bslib::card(
          shiny::radioButtons("stick_mode", NULL, c("Sequence over a cycle" = "cycle",
                                                    "Single frame" = "frame")),
          shiny::conditionalPanel("input.stick_mode == 'cycle'",
                                  shiny::selectInput("stick_cycle", "Cycle", choices = NULL),
                                  shiny::sliderInput("stick_n", "Frames", 3, 15, 9, 1)),
          shiny::conditionalPanel("input.stick_mode == 'frame'",
                                  shiny::uiOutput("frame_slider")),
          shiny::radioButtons("stick_plane", "Plane", c("Sagittal" = "sagittal",
                                                        "Frontal" = "frontal"), inline = TRUE)),
        bslib::card(shiny::plotOutput("stick", height = "460px"))
      )
    ),
    bslib::nav_panel(
      "Interactive 3D",
      shiny::uiOutput("scene_ui")
    ),
    bslib::nav_panel(
      "Filtering",
      bslib::layout_columns(
        col_widths = c(7, 5),
        bslib::card(bslib::card_header("Residual analysis (Winter)"),
                    shiny::plotOutput("residual", height = "380px")),
        bslib::card(bslib::card_header("Processing log"), shiny::tableOutput("log"))
      )
    ),
    bslib::nav_panel(
      "Export",
      bslib::layout_columns(
        col_widths = c(6, 6),
        bslib::card(
          bslib::card_header("Results"),
          shiny::downloadButton("dl_events", "Events (CSV)"),
          shiny::downloadButton("dl_cycles", "Cycles (CSV)"),
          shiny::downloadButton("dl_st", "Spatiotemporal parameters (CSV)"),
          shiny::downloadButton("dl_curves", "Normalised curves (CSV)"),
          shiny::tags$hr(),
          shiny::textInput("deid", "Pseudonym for the C3D export", "S01"),
          shiny::p(class = "gait-note", "The C3D export removes known identifier fields. Review custom metadata and free text before sharing."),
          shiny::downloadButton("dl_c3d", "Processed trial (C3D)")),
        bslib::card(
          bslib::card_header("Reproduce in R"),
          shiny::verbatimTextOutput("code"),
          shiny::downloadButton("dl_code", "R script"))
      )
    ),
    bslib::nav_spacer(),
    bslib::nav_menu(
      "About", align = "right",
      bslib::nav_item(shiny::tags$a("Documentation", href = "https://cttir.github.io/gaitR/",
                                    target = "_blank", rel = "noopener")),
      bslib::nav_item(shiny::tags$a("Source code", href = "https://github.com/CTTIR/gaitR",
                                    target = "_blank", rel = "noopener"))
    )
  )
}

# ---- server -------------------------------------------------------------------

.app_server <- function(initial = NULL) {
  function(input, output, session) {
    if (!is.null(initial)) {
      shiny::updateSelectInput(session, "source",
                               choices = c("Trial passed to gait_app()" = "given",
                                           "Example: able-bodied adult" = "healthy",
                                           "Example: after stroke" = "stroke",
                                           "Simulated trial" = "sim", "Upload a file" = "upload"),
                               selected = "given")
    }
    fail <- function(e) {
      shiny::showNotification(conditionMessage(e), type = "error", duration = 8)
      NULL
    }

    raw <- shiny::reactive({
      src <- input$source
      if (src == "given") return(initial)
      if (src %in% c("healthy", "stroke")) {
        return(.gait_data("vancriekinge_trials")[[paste0(src, "_", input$example_trial)]])
      }
      if (src == "sim") {
        return(gait_simulate(n_strides = 8, speed = input$sim_speed,
                             cadence = input$sim_cadence, asymmetry = input$sim_asym,
                             noise = input$sim_noise, seed = input$sim_seed))
      }
      shiny::req(input$upload)
      path <- input$upload$datapath
      tryCatch({
        x <- .app_read_upload(path, input$kp_rate)
        if (!is.null(x$signals) && !length(gait_point_names(x)) &&
            !is.null(input$marker_upload)) {
          marker <- suppressMessages(gait_read(input$marker_upload$datapath))
          if (!length(gait_point_names(marker, c("marker", "keypoint", "virtual")))) {
            cli::cli_abort("The attached trial has no marker trajectories.")
          }
          if (min(gait_time(marker)) < min(gait_time(x)) - 1e-8 ||
              max(gait_time(marker)) > max(gait_time(x)) + 1e-8) {
            cli::cli_abort("The signal recording must cover the attached marker trial on the same clock.")
          }
          import <- x$provenance$app_import
          x <- gait_add_signals(marker, x)
          x$provenance$app_import <- import
          x$provenance$app_import$attached_markers <- TRUE
        }
        x
      }, error = fail)
    })

    residual <- shiny::reactive({
      x <- raw()
      shiny::req(x)
      if (!length(gait_point_names(x, c("marker", "keypoint")))) return(NULL)
      tryCatch(gait_residual_cutoff(gait_fill_gaps(x, max_gap = max(1, input$max_gap))),
               error = function(e) NULL)
    })

    cutoff <- shiny::reactive({
      switch(input$filter_mode,
             none = NA_real_,
             fixed = input$cutoff,
             auto = { r <- residual(); if (is.null(r)) 6 else r$cutoff })
    })

    processed <- shiny::reactive({
      x <- raw()
      shiny::req(x)
      tryCatch(.app_process(x, max_gap = input$max_gap, cutoff = cutoff(),
                            use_fp = input$use_fp, method = input$method,
                            cycle_source = input$cycle_source), error = fail)
    })

    trial <- shiny::reactive({
      x <- processed()
      shiny::validate(shiny::need(!is.null(x), "Load a trial to start."))
      x
    })

    has_cycles <- shiny::reactive(!is.null(trial()$cycles) && any(trial()$cycles$valid))

    st <- shiny::reactive({
      if (!has_cycles()) return(NULL)
      tryCatch(gait_spatiotemporal(trial()), error = function(e) NULL)
    })

    # variable choices follow the loaded trial
    shiny::observe({
      x <- trial()
      v <- c(gait_point_names(x, c("angle", "moment", "power", "force")),
             if (!is.null(x$signals)) colnames(x$signals))
      sel <- intersect(c("LHipAngles", "RHipAngles", "LKneeAngles", "RKneeAngles",
                         "LAnkleAngles", "RAnkleAngles"), v)
      if (!length(sel)) sel <- utils::head(v, 6)
      shiny::updateSelectizeInput(session, "variables", choices = v, selected = sel)
      cyc <- x$cycles[x$cycles$valid, ]
      ch <- if (nrow(cyc)) stats::setNames(which(x$cycles$valid),
                                           sprintf("%s %d (%.2f\u2013%.2f s)", cyc$side,
                                                   cyc$cycle, cyc$start_time, cyc$end_time))
      shiny::updateSelectInput(session, "stick_cycle", choices = ch)
    })

    # ---- overview ----
    output$boxes <- shiny::renderUI({
      x <- trial()
      s <- st()
      n_l <- sum(x$cycles$valid & x$cycles$side == "left")
      n_r <- sum(x$cycles$valid & x$cycles$side == "right")
      val <- function(p, d) if (is.null(s) || !p %in% names(s)) "\u2013" else
        formatC(mean(s[[p]], na.rm = TRUE), format = "f", digits = d)
      bslib::layout_columns(
        fill = FALSE,
        bslib::value_box("Duration", sprintf("%.2f s", gait_n_frames(x) / x$rate),
                         sprintf("%g Hz, %s", x$rate, x$space)),
        bslib::value_box("Gait cycles", sprintf("%d L / %d R", n_l, n_r),
                         paste("events:", x$provenance$app_config$cycle_source %||% "unavailable")),
        bslib::value_box("Walking speed", paste(val("speed", 2), "m/s")),
        bslib::value_box("Cadence", paste(val("cadence", 1), "steps/min")),
        bslib::value_box("Stride length", paste(val("stride_length", 2), "m"))
      )
    })
    output$capabilities <- shiny::renderText(paste(trial()$provenance$app_config$notes,
                                                  collapse = " "))
    output$overview_events <- shiny::renderPlot({
      x <- trial()
      if (isTRUE(x$provenance$app_config$detect)) plot_gait_events(x) else .app_signal_plot(x)
    }, res = 96, alt = function() {
      x <- trial()
      if (isTRUE(x$provenance$app_config$detect)) {
        sprintf("Heel and toe trajectories over recording time, with %d foot strike and foot off annotations. The Events table gives their times and sources.",
          sum(x$events$type %in% c("foot_strike", "foot_off")))
      } else sprintf("Scalar signals over recording time in seconds; %d channels retain their recorded units.", ncol(x$signals))
    })
    output$signals_plot <- shiny::renderPlot(.app_signal_plot(trial()), res = 96,
      alt = "Recorded scalar signals over time in seconds, separated by channel and labelled with their units. Missing samples interrupt the curves.")
    output$trial_print <- shiny::renderPrint(print(trial()))
    output$history <- shiny::renderTable({
      h <- gait_history(trial())
      h[, intersect(c("step", "details"), names(h)), drop = FALSE]
    })

    # ---- events ----
    output$events_plot <- shiny::renderPlot({
      shiny::validate(shiny::need(isTRUE(trial()$provenance$app_config$detect),
                                  "Event trajectories require heel, toe and pelvis markers."))
      plot_gait_events(trial())
    }, res = 96, alt = function() sprintf(
      "Heel and toe trajectories over recording time, with %d foot strike and foot off annotations. Compare event sources in the accompanying table; annotations alone do not establish detector accuracy.",
      sum(trial()$events$type %in% c("foot_strike", "foot_off"))))
    output$events_table <- shiny::renderTable({
      e <- trial()$events
      e <- e[order(e$time), ]
      e$time <- sprintf("%.3f", e$time)
      e
    })
    output$compare_summary <- shiny::renderTable({
      x <- trial()
      ref <- input$compare_ref
      shiny::validate(shiny::need(any(x$events$source == ref),
                                  "No events from this reference in the trial."))
      sm <- attr(gait_compare_events(x, reference = ref), "summary")
      sm <- sm[, c("type", "n", "n_matched", "n_missed", "bias_ms", "mae_ms",
                   "within_20ms_pct", "all_reference_within_20ms_pct")]
      sm$type <- c(foot_off = "Foot off", foot_strike = "Foot strike")[sm$type]
      names(sm) <- c("Event", "References", "Matched", "Missed", "Bias", "MAE",
                     "Matched within 20 ms %", "All references within 20 ms %")
      sm
    }, digits = 1)

    # ---- curves ----
    curves <- shiny::reactive({
      shiny::validate(shiny::need(has_cycles(), "No valid gait cycles in this trial."),
                      shiny::need(length(input$variables) > 0, "Choose variables."))
      tryCatch(gait_normalise(trial(), variables = input$variables), error = fail)
    })
    output$curves <- shiny::renderPlot({
      d <- curves()
      shiny::req(d)
      ref <- if (isTRUE(input$show_ref)) .gait_data("vancriekinge_reference")
      plot_gait_curves(d, component = input$component, reference = ref, x = trial(),
                       cycles = isTRUE(input$show_cycles), band = isTRUE(input$show_band),
                       ncol = 3)
    }, res = 96, alt = function() paste0(
      "Selected variables across 0 to 100 percent of the gait cycle: ",
      paste(input$variables, collapse = ", "), ". Anatomical left and right sides are compared; units are labelled per variable.",
      if (isTRUE(input$show_band)) " Shading shows variation between recorded cycles." else "",
      if (isTRUE(input$show_ref)) " Reference bands are included where variables match." else ""))
    gps <- shiny::reactive({
      x <- trial()
      shiny::validate(shiny::need(has_cycles(), "No valid gait cycles."))
      vars <- intersect(c(outer(c("L", "R"), c("PelvisAngles", "HipAngles", "KneeAngles",
                                              "AnkleAngles", "FootProgressAngles"), paste0)),
                        gait_point_names(x))
      shiny::validate(shiny::need(length(vars) > 0,
                                  "Needs Plug-in Gait angles (not available for this trial)."))
      gait_profile_score(gait_normalise(x, variables = vars),
                          .gait_data("vancriekinge_reference"), allow_partial = TRUE)
    })
    output$gps <- shiny::renderTable({
      g <- gps()
      data.frame(Variable = g$label, Side = g$side, Degrees = g$gvs,
                  Coverage = paste0(g$n_variables, "/", g$n_expected),
                  Complete = g$complete, Missing = g$missing)
    }, digits = 1, na = "")

    # ---- spatiotemporal ----
    output$st_summary <- shiny::renderTable({
      s <- st()
      shiny::req(s)
      .st_table(gait_spatiotemporal_summary(s))
    })
    output$st_plot <- shiny::renderPlot({
      s <- st()
      shiny::req(s)
      plot_spatiotemporal(s)
    }, res = 96, alt = function() sprintf(
      "Spatiotemporal outcomes for %d valid cycles, separated by anatomical side. Each observation is a gait cycle from this recording, not an independent participant; units vary by parameter.",
      nrow(st())))

    # ---- stick ----
    output$frame_slider <- shiny::renderUI({
      x <- trial()
      t <- gait_time(x)
      shiny::sliderInput("stick_time", "Time (s)", min = round(min(t), 2),
                         max = round(max(t), 2), value = round(min(t), 2),
                         step = round(1 / x$rate, 3),
                         animate = shiny::animationOptions(interval = 120, loop = TRUE))
    })
    output$stick <- shiny::renderPlot({
      x <- trial()
      if (input$stick_mode == "cycle") {
        shiny::validate(shiny::need(nzchar(input$stick_cycle %||% ""), "No valid cycles."))
        plot_stick(x, cycle = as.integer(input$stick_cycle), n = input$stick_n,
                   plane = input$stick_plane)
      } else {
        shiny::req(input$stick_time)
        plot_stick(x, time = input$stick_time, plane = input$stick_plane)
      }
    }, res = 96, alt = function() paste0(
      "Marker-based stick figure in the ", input$stick_plane, " plane. ",
      if (identical(input$stick_mode, "cycle"))
        "Successive poses span the selected gait cycle; gaps in tracking remain visible." else
        sprintf("Pose at %.2f seconds on the recording clock.", input$stick_time)))

    # ---- filtering ----
    output$scene_ui <- shiny::renderUI({
      x <- trial()
      if (x$space != "lab" || !length(gait_point_names(x))) {
        return(shiny::p("Interactive 3D requires a trial with laboratory marker coordinates."))
      }
      if (!all(vapply(c("htmlwidgets", "htmltools", "plotly"), requireNamespace,
                       logical(1), quietly = TRUE))) {
        return(shiny::p("Install htmlwidgets, htmltools and plotly to use interactive 3D."))
      }
      gait_widget_output("scene", height = "760px")
    })
    if (all(vapply(c("htmlwidgets", "htmltools", "plotly"), requireNamespace,
                    logical(1), quietly = TRUE))) {
      output$scene <- render_gait_widget({
        x <- trial()
        shiny::validate(shiny::need(x$space == "lab" && length(gait_point_names(x)),
                                    "Laboratory marker coordinates are required."))
        gait_widget(x)
      })
    }
    output$residual <- shiny::renderPlot({
      r <- residual()
      shiny::validate(shiny::need(!is.null(r), "No marker or keypoint trajectories to analyse."))
      plot_residual_cutoff(r)
    }, res = 96, alt = function() sprintf(
      "Residual displacement across candidate filter cutoff frequencies. The estimated cutoff is %.2f Hz; inspect the residual curve before applying this processing choice.",
      residual()$cutoff))
    output$log <- shiny::renderTable({
      h <- gait_history(trial())
      h[, intersect(c("step", "details"), names(h)), drop = FALSE]
    })

    # ---- export ----
    csv <- function(name, fun) {
      shiny::downloadHandler(
        filename = function() paste0("gaitR_", name, ".csv"),
        content = function(file) utils::write.csv(fun(), file, row.names = FALSE))
    }
    output$dl_events <- csv("events", function() trial()$events)
    output$dl_cycles <- csv("cycles", function() trial()$cycles)
    output$dl_st <- csv("spatiotemporal", function() st())
    output$dl_curves <- csv("curves", function() curves())
    output$dl_gps <- csv("profile_scores", function() gps())
    output$dl_signals <- csv("signals", function() .app_signals_long(trial()))
    output$dl_c3d <- shiny::downloadHandler(
      filename = function() "gaitR_trial.c3d",
      content = function(file) {
        x <- trial()
        id <- input$deid
        if (!nzchar(id)) id <- "S01"
        x <- gait_deidentify(x, id = id)
        gait_write_c3d(x, file)
      })
    code <- shiny::reactive(.app_code(input, trial()$provenance$app_config))
    output$code <- shiny::renderText(code())
    output$dl_code <- shiny::downloadHandler(
      filename = function() "gaitR_analysis.R",
      content = function(file) writeLines(code(), file))
  }
}

# Spatiotemporal summary as parameter x side, "mean (SD)".
.st_table <- function(sm) {
  sm <- as.data.frame(sm)
  lab <- c(speed = "Speed (m/s)", cadence = "Cadence (steps/min)",
           stride_time = "Stride time (s)", step_time = "Step time (s)",
           stride_length = "Stride length (m)", step_length = "Step length (m)",
           step_width = "Step width (m)", stance_pct = "Stance (%)", swing_pct = "Swing (%)",
           double_support_pct = "Double support (%)")
  sm <- sm[sm$parameter %in% names(lab), ]
  dig <- ifelse(sm$parameter %in% c("cadence", "stance_pct", "swing_pct",
                                    "double_support_pct"), 1, 2)
  sm$txt <- ifelse(is.finite(sm$sd),
                   sprintf("%.*f (%.*f)", dig, sm$mean, dig, sm$sd),
                   sprintf("%.*f", dig, sm$mean))
  out <- data.frame(Parameter = unname(lab[unique(sm$parameter)]))
  for (sd in c("left", "right", "both")) {
    v <- sm[sm$side == sd, ]
    out[[c(left = "Left", right = "Right", both = "Both")[[sd]]]] <-
      v$txt[match(unique(sm$parameter), v$parameter)]
  }
  out$Parameter <- factor(out$Parameter, levels = unname(lab))
  out <- out[order(out$Parameter), ]
  out$Parameter <- as.character(out$Parameter)
  out
}

# Resolve actual operations once; both the UI and export use this record.
.app_process <- function(x, max_gap, cutoff, use_fp, method, cycle_source) {
  config <- list(max_gap = 0L, cutoff = NA_real_, forceplate = FALSE,
                  detect = FALSE, method = method, cycle_source = NULL,
                  has_cycles = FALSE, notes = character(0),
                  import = x$provenance$app_import %||% list(rate = NULL))
  if (max_gap > 0 && length(gait_point_names(x))) {
    x <- gait_fill_gaps(x, max_gap = max_gap)
    config$max_gap <- max_gap
  }
  filter_points <- gait_point_names(x, c("marker", "virtual", "keypoint"))
  if (length(filter_points) && is.finite(cutoff) && cutoff > 0 && cutoff < x$rate / 2) {
    x <- gait_filter(x, cutoff = cutoff)
    config$cutoff <- cutoff
  } else if (length(filter_points) && is.finite(cutoff)) {
    config$notes <- c(config$notes, "Filtering skipped: the cut-off is outside the trial's usable frequency range.")
  }
  if (isTRUE(use_fp) && !is.null(x$analogs) &&
      !is.null(x$provenance$c3d_parameters$FORCE_PLATFORM)) {
    fp <- tryCatch(gait_events_forceplate(x), error = function(e) e)
    if (inherits(fp, "error")) {
      config$notes <- c(config$notes, paste("Force-plate events unavailable:", conditionMessage(fp)))
    } else {
      x <- fp
      config$forceplate <- TRUE
    }
  }
  heels <- vapply(c("left", "right"), function(sd)
    !is.na(gait_find_marker(x, "heel", sd)) && !is.na(gait_find_marker(x, "toe", sd)), logical(1))
  pelvis <- if (any(heels)) tryCatch(.pelvis_centre(x), error = function(e) NULL) else NULL
  if (!is.null(pelvis)) {
    detected <- tryCatch(gait_detect_events(x, method = method), error = function(e) e)
    if (inherits(detected, "error")) {
      config$notes <- c(config$notes, paste("Marker events unavailable:", conditionMessage(detected)))
    } else {
      x <- detected
      config$detect <- TRUE
      config$event_methods <- unique(x$events$method[x$events$source == "algorithm"])
    }
  } else {
    config$notes <- c(config$notes,
      "Marker event detection needs heel, toe and pelvis trajectories. Available signals can still be inspected and exported.")
  }
  available <- unique(x$events$source[x$events$type == "foot_strike"])
  candidates <- unique(c(cycle_source, "algorithm", "file", "forceplate", "user"))
  source <- candidates[candidates %in% available][1]
  if (length(source) && !is.na(source)) {
    cycled <- tryCatch(gait_cycles(x, source = source), error = function(e) e)
    if (inherits(cycled, "error")) {
      config$notes <- c(config$notes, paste("Cycles unavailable:", conditionMessage(cycled)))
    } else {
      x <- cycled
      config$cycle_source <- source
      config$has_cycles <- any(x$cycles$valid)
      if (!identical(source, cycle_source)) {
        config$notes <- c(config$notes, sprintf("Cycle source resolved to %s; %s events are unavailable.",
                                                source, cycle_source))
      }
    }
  }
  x$provenance$app_config <- config
  x
}

.app_read_upload <- function(path, rate) {
  used_rate <- NULL
  x <- tryCatch(suppressMessages(gait_read(path)), error = function(e) {
    if (!grepl("rate", conditionMessage(e), fixed = TRUE)) stop(e)
    used_rate <<- rate
    suppressMessages(gait_read(path, rate = rate))
  })
  x$provenance$app_import <- list(rate = used_rate)
  x
}

.app_signals_long <- function(x) {
  shiny::validate(shiny::need(!is.null(x$signals) && ncol(x$signals),
                              "This trial has no scalar signals."))
  do.call(rbind, lapply(seq_len(ncol(x$signals)), function(j) {
    data.frame(time = gait_time(x), channel = colnames(x$signals)[j],
                unit = x$signal_info$unit[j], value = x$signals[, j])
  }))
}

.app_signal_plot <- function(x) {
  d <- .app_signals_long(x)
  d$label <- ifelse(nzchar(d$unit), paste0(d$channel, " (", d$unit, ")"), d$channel)
  ggplot2::ggplot(d, ggplot2::aes(x = .data$time, y = .data$value)) +
    ggplot2::geom_line(colour = gait_colours()[["both"]], linewidth = 0.5, na.rm = TRUE) +
    ggplot2::facet_wrap(~label, scales = "free_y", ncol = 2) +
    ggplot2::labs(x = "Time (s)", y = NULL) + theme_gait()
}

# An R script reproducing only the operations that the app actually applied.
.app_code <- function(input, config) {
  quote_r <- function(x) paste(deparse(as.character(x)), collapse = "")
  read <- switch(input$source,
    healthy = sprintf("x <- vancriekinge_trials$healthy_%s", input$example_trial),
    stroke = sprintf("x <- vancriekinge_trials$stroke_%s", input$example_trial),
    sim = sprintf(paste0("x <- gait_simulate(n_strides = 8, speed = %g, cadence = %g,\n",
                         "                   asymmetry = %g, noise = %g, seed = %g)"),
                  input$sim_speed, input$sim_cadence, input$sim_asym, input$sim_noise,
                  input$sim_seed),
    given = "x <- my_trial  # the trial passed to gait_app()",
    upload = sprintf("x <- gait_read(%s%s)", quote_r(input$upload$name %||% "file"),
                      if (is.null(config$import$rate)) "" else
                        sprintf(", rate = %g", config$import$rate)))
  lines <- c("library(gaitR)", "", read)
  if (isTRUE(config$import$attached_markers)) {
    lines <- c(lines, sprintf("markers <- gait_read(%s)", quote_r(input$marker_upload$name)),
                "x <- gait_add_signals(markers, x)")
  }
  if (config$max_gap > 0) lines <- c(lines, sprintf("x <- gait_fill_gaps(x, max_gap = %d)",
                                                   as.integer(config$max_gap)))
  if (is.finite(config$cutoff)) {
    lines <- c(lines, if (input$filter_mode == "auto")
      "# cut-off selected by residual analysis for this recording",
      sprintf("x <- gait_filter(x, cutoff = %.17g)", config$cutoff))
  }
  if (isTRUE(config$forceplate)) lines <- c(lines, "x <- gait_events_forceplate(x)")
  if (isTRUE(config$detect)) {
    lines <- c(lines, sprintf("x <- gait_detect_events(x, method = %s)", quote_r(config$method)))
  }
  if (!is.null(config$cycle_source)) {
    lines <- c(lines, sprintf("x <- gait_cycles(x, source = %s)", quote_r(config$cycle_source)))
  }
  if (isTRUE(config$has_cycles)) {
    lines <- c(lines, "st <- gait_spatiotemporal(x)", "gait_spatiotemporal_summary(st)")
    if (length(input$variables)) {
      lines <- c(lines, sprintf("curves <- gait_normalise(x, variables = %s)", quote_r(input$variables)),
                   sprintf("plot_gait_curves(curves, component = %s, reference = %s, x = x)",
                             quote_r(input$component), if (isTRUE(input$show_ref)) "vancriekinge_reference" else "NULL"))
    }
  } else {
    lines <- c(lines, "# No valid cycles were available; inspect recording-clock samples.",
                 "events <- x$events", "signals <- x$signals", "time <- gait_time(x)")
  }
  paste(lines, collapse = "\n")
}
