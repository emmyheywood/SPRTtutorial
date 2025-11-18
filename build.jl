# build.jl  (at the repo root)

import Pkg

# 1. Activate the project environment for the build
Pkg.activate(@__DIR__)
Pkg.instantiate()

# 2. Load Literate
using Literate

# 3. Define input and output folders
src_dir = joinpath(@__DIR__, "literate")
nb_dir  = joinpath(@__DIR__, "notebooks")
md_dir  = joinpath(@__DIR__, "build_md")   # where .md for PDFs will go

mkpath(nb_dir)  # make sure the output dir exists
mkpath(md_dir)

# 4. Convert one file to a notebook (we'll add more later)
Literate.notebook(
    joinpath(src_dir, "sprtsim-1.jl"),
    nb_dir;
    execute = false,
)

# 5. Generate markdown from sprtsim-1.jl (for PDF)
md_path = Literate.markdown(
    joinpath(src_dir, "sprtsim-1.jl"),
    md_dir;
    execute = false,
)

# 6. Convert the markdown to PDF using pandoc
pdf_path = replace(md_path, r"\.md$" => ".pdf")
