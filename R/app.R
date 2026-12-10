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
#' and nothing is sent elsewhere. Person identifiers in C3D files are removed
#' on reading, as with [gait_read_c3d()].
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
          shiny::p(class = "gait-note",
                   "Files stay on this computer; person identifiers in C3D files are removed."))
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
      tryCatch(
        tryCatch(suppressMessages(gait_read(path)),
                 error = function(e) {
                   if (grepl("rate", conditionMessage(e))) {
                     suppressMessages(gait_read(path, rate = input$kp_rate))
                   } else stop(e)
                 }),
        error = fail)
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
      tryCatch({
        if (input$max_gap > 0) x <- gait_fill_gaps(x, max_gap = input$max_gap)
        if (is.finite(cutoff()) && cutoff() < x$rate / 2) x <- gait_filter(x, cutoff = cutoff())
        if (isTRUE(input$use_fp) && !is.null(x$analogs) &&
            !is.null(x$provenance$c3d_parameters$FORCE_PLATFORM)) {
          x <- tryCatch(gait_events_forceplate(x), error = function(e) x)
        }
        x <- gait_detect_events(x, method = input$method)
        src <- input$cycle_source
        if (!any(x$events$source == src)) src <- "algorithm"
        gait_cycles(x, source = src)
      }, error = fail)
    })

    trial <- shiny::reactive({
      x <- processed()
      shiny::validate(shiny::need(!is.null(x), "Load a trial to start."))
      x
    })

    has_cycles <- shiny::reactive(!is.null(trial()$cycles) && any(trial()$cycles$valid))

    st <- shiny::reactive({
      shiny::validate(shiny::need(has_cycles(), "No valid gait cycles in this trial."))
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
                         paste("events:", input$method)),
        bslib::value_box("Walking speed", paste(val("speed", 2), "m/s")),
        bslib::value_box("Cadence", paste(val("cadence", 1), "steps/min")),
        bslib::value_box("Stride length", paste(val("stride_length", 2), "m"))
      )
    })
    output$overview_events <- shiny::renderPlot(plot_gait_events(trial()), res = 96)
    output$trial_print <- shiny::renderPrint(print(trial()))
    output$history <- shiny::renderTable({
      h <- gait_history(trial())
      h[, intersect(c("step", "details"), names(h)), drop = FALSE]
    })

    # ---- events ----
    output$events_plot <- shiny::renderPlot(plot_gait_events(trial()), res = 96)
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
      sm$type <- c(foot_off = "Foot off", foot_strike = "Foot strike")[sm$type]
      names(sm) <- c("Event", "n", "Detected %", "Bias", "SD", "MAE", "Within 20 ms %")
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
    }, res = 96)
    output$gps <- shiny::renderTable({
      x <- trial()
      shiny::validate(shiny::need(has_cycles(), "No valid gait cycles."))
      vars <- intersect(c(outer(c("L", "R"), c("PelvisAngles", "HipAngles", "KneeAngles",
                                              "AnkleAngles", "FootProgressAngles"), paste0)),
                        gait_point_names(x))
      shiny::validate(shiny::need(length(vars) > 0,
                                  "Needs Plug-in Gait angles (not available for this trial)."))
      g <- gait_profile_score(gait_normalise(x, variables = vars),
                              .gait_data("vancriekinge_reference"))
      w <- stats::reshape(as.data.frame(g[, c("label", "side", "gvs")]), idvar = "label",
                          timevar = "side", direction = "wide")
      names(w) <- sub("^gvs\\.", "", names(w))
      names(w)[1] <- "Variable"
      names(w) <- sub("^left$", "Left", sub("^right$", "Right", sub("^both$", "Both", names(w))))
      w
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
    }, res = 96)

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
    }, res = 96)

    # ---- filtering ----
    output$residual <- shiny::renderPlot({
      r <- residual()
      shiny::validate(shiny::need(!is.null(r), "No marker or keypoint trajectories to analyse."))
      plot_residual_cutoff(r)
    }, res = 96)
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
    output$dl_c3d <- shiny::downloadHandler(
      filename = function() "gaitR_trial.c3d",
      content = function(file) {
        x <- trial()
        id <- input$deid
        if (!nzchar(id)) id <- "S01"
        x <- gait_deidentify(x, id = id)
        gait_write_c3d(x, file)
      })
    code <- shiny::reactive(.app_code(input, cutoff()))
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

# An R script that reproduces the app's settings.
.app_code <- function(input, cutoff) {
  read <- switch(input$source,
    healthy = sprintf("x <- vancriekinge_trials$healthy_%s", input$example_trial),
    stroke = sprintf("x <- vancriekinge_trials$stroke_%s", input$example_trial),
    sim = sprintf(paste0("x <- gait_simulate(n_strides = 8, speed = %g, cadence = %g,\n",
                         "                   asymmetry = %g, noise = %g, seed = %g)"),
                  input$sim_speed, input$sim_cadence, input$sim_asym, input$sim_noise,
                  input$sim_seed),
    given = "x <- my_trial  # the trial passed to gait_app()",
    upload = sprintf('x <- gait_read("%s")', gsub('"', "", input$upload$name %||% "file")))
  lines <- c("library(gaitR)", "", read)
  if (input$max_gap > 0) lines <- c(lines, sprintf("x <- gait_fill_gaps(x, max_gap = %d)",
                                                   as.integer(input$max_gap)))
  if (is.finite(cutoff)) {
    lines <- c(lines, if (input$filter_mode == "auto")
      "# cut-off from gait_residual_cutoff(x)$cutoff",
      sprintf("x <- gait_filter(x, cutoff = %g)", cutoff))
  }
  if (isTRUE(input$use_fp) && input$source %in% c("healthy", "stroke", "upload", "given")) {
    lines <- c(lines, "x <- gait_events_forceplate(x)  # C3D files with force plates")
  }
  lines <- c(lines,
             sprintf('x <- gait_detect_events(x, method = "%s")', input$method),
             sprintf('x <- gait_cycles(x, source = "%s")', input$cycle_source),
             "st <- gait_spatiotemporal(x)",
             "gait_spatiotemporal_summary(st)",
             sprintf("curves <- gait_normalise(x, variables = c(%s))",
                     paste0('"', input$variables, '"', collapse = ", ")),
             sprintf('plot_gait_curves(curves, component = "%s", reference = vancriekinge_reference, x = x)',
                     input$component))
  paste(lines, collapse = "\n")
}
