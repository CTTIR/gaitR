ext <- function(name) system.file("extdata", name, package = "gaitR", mustWork = TRUE)

# Signed error of each true event to the nearest detected event of the same
# side and type (seconds); NA when nothing was detected.
event_errors <- function(detected, truth, type) {
  out <- c()
  for (s in c("left", "right")) {
    a <- detected$time[detected$side == s & detected$type == type &
                         detected$source == "algorithm"]
    b <- truth$time[truth$side == s & truth$type == type]
    if (!length(b)) next
    out <- c(out, vapply(b, function(z) {
      if (!length(a)) return(NA_real_)
      d <- a - z
      d[which.min(abs(d))]
    }, numeric(1)))
  }
  out
}
