# Job Application Pipeline

A PowerShell-based job application evidence ingestion pipeline.

This project converts job-related PDF evidence into a structured CSV dataset for tracking and reporting.

## Workflow

Print to PDF  
→ stage-job-pdf / add-job-pdf  
→ rename to standard format  
→ import to CSV  
→ archive processed PDF  
→ generate weekly report  

## Filename Format

YYYY-MM-DD_Company_Role_Status.pdf

Example:

2026-03-10_Mercury-Insurance_Security-Engineer_Applied.pdf

## Scripts

scripts/stage-job-pdf.ps1  
Prompts for metadata and renames the PDF into the standard format.

scripts/import-job-pdfs.ps1  
Parses staged filenames, imports rows into CSV, and archives processed evidence.

scripts/job-weekly-report.ps1  
Generates weekly statistics from the CSV dataset.

## Example Dataset

examples/example_job_applications.csv

## Example Commands

stage-job-pdf "C:\Users\benjamin\Downloads\example.pdf"

import-job-pdfs

add-job-pdf "C:\Users\benjamin\Downloads\example.pdf"

## Design Goals

deterministic inputs  
terminal-driven workflow  
duplicate protection  
simple recovery path  
evidence separated from dataset  

## Security Note

Do not publish real job application records or employer emails.  
Only sanitized examples should appear in the repository.

## License

MIT
