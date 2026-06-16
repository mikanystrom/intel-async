# plot.gp -- Generate ILT result figures for results.tex
#
# Usage: cd doc && gnuplot plot.gp
#
# Produces: target.pdf, unopt-aerial.pdf, unopt-resist.pdf,
#           opt-mask.pdf, opt-aerial.pdf, opt-resist.pdf,
#           convergence.pdf

# Common settings for 2D image plots
reset
set size ratio 1
set xrange [-0.5:63.5]
set yrange [63.5:-0.5]       # flip y so row 0 is at top
set xlabel "x (pixels)" font ",11"
set ylabel "y (pixels)" font ",11"
set tics font ",10"
set cbtics font ",10"
unset key

# Pixel coordinates to nm: multiply by 50nm pitch
set xtics ("0" 0, "800" 16, "1600" 32, "2400" 48, "3200" 64)
set ytics ("0" 0, "800" 16, "1600" 32, "2400" 48, "3200" 64)
set xlabel "x (nm)" font ",11"
set ylabel "y (nm)" font ",11"

# --- Target ---
set terminal pdfcairo enhanced font "Helvetica,11" size 3.8,3.4
set output "target.pdf"
set title "Target Pattern" font ",13"
set palette defined (0 "white", 1 "black")
set cbrange [0:1]
set colorbox
plot 'target.dat' matrix with image

# --- Unoptimized aerial intensity ---
set output "unopt-aerial.pdf"
set title "Aerial Intensity (No Optimization)" font ",13"
set palette defined (0 "black", 0.25 "#000080", 0.5 "#0060ff", \
                     0.75 "#ff8000", 1.0 "yellow")
set cbrange [0:1]
plot 'unopt-aerial.dat' matrix with image

# --- Unoptimized resist ---
set output "unopt-resist.pdf"
set title "Resist Image (No Optimization)" font ",13"
set palette defined (0 "white", 0.5 "#aaaaff", 1 "#000080")
set cbrange [0:1]
plot 'unopt-resist.dat' matrix with image

# --- Optimized mask ---
set output "opt-mask.pdf"
set title "Optimized Mask" font ",13"
set palette defined (0 "white", 0.2 "#ffe0c0", 0.5 "#ff6000", \
                     0.8 "#cc0000", 1.0 "black")
set cbrange [0:1]
plot 'opt-mask.dat' matrix with image

# --- Optimized aerial intensity ---
set output "opt-aerial.pdf"
set title "Aerial Intensity (After Optimization)" font ",13"
set palette defined (0 "black", 0.25 "#000080", 0.5 "#0060ff", \
                     0.75 "#ff8000", 1.0 "yellow")
set cbrange [0:1]
plot 'opt-aerial.dat' matrix with image

# --- Optimized resist ---
set output "opt-resist.pdf"
set title "Resist Image (After Optimization)" font ",13"
set palette defined (0 "white", 0.5 "#aaaaff", 1 "#000080")
set cbrange [0:1]
plot 'opt-resist.dat' matrix with image

# --- Convergence plot ---
reset
set terminal pdfcairo enhanced font "Helvetica,11" size 5.5,3.5
set output "convergence.pdf"
set title "Optimization Convergence" font ",13"
set xlabel "Iteration" font ",11"
set ylabel "Cost  J(M)" font ",11"
set logscale y
set grid
set key top right font ",10"
set style line 1 lc rgb "#cc0000" lw 2.5
plot 'convergence.dat' using 1:2 with lines ls 1 title "L_2 cost"
