@"

\# Site Monitoring Tools



PowerShell utilities for checking website availability.



\## Scripts



check-site.ps1  

Simple True/False reachability test.



check-site-smart.ps1  

Allows domain-only input and automatically adds https://.



check-site-multi.ps1  

Checks multiple domains and prints a table of results.



site-tools.ps1  

Interactive menu wrapper for running the tools.



\## Example Usage



Single check:



check-site google.com



Multiple checks:



check-site github.com reddit.com microsoft.com



Menu mode:



.\\site-tools.ps1

"@ | Set-Content docs\\site-tools.md

