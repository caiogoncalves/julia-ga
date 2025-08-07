using GoogleCloud
using DataFrames
using Dates
include("src/GoogleData.jl")
using .GoogleData

# --- Configuration ---
const ID = "148386669"
const START_DATE = "2020-06-10"
const END_DATE = "2020-06-19"
const METRICS = ["sessions", "users"]
const DIMENSIONS = ["date", "source", "medium"]
const SHEET_ID = "1yfcbeGP12wEeHG8_qcsaBTcizKpeR0L-XyZ5OeLxGEk"
const CREDENTIALS_FILE = "credentials.json"

function main()
    # --- Authorization ---
    creds = JSONCredentials(CREDENTIALS_FILE)
    session = GoogleSession(creds, ["analytics", "spreadsheets"])
    headers = ga_session(session)

    # --- Data Extraction ---
    println("Extracting data from Google Analytics...")
    ga_data = ga_extract(headers, ID, START_DATE, END_DATE, METRICS, DIMENSIONS)

    if isempty(ga_data)
        println("No data extracted from Google Analytics. Exiting.")
        return
    end
    println("Successfully extracted $(size(ga_data, 1)) rows of data.")

    # --- Data Loading ---
    println("Writing data to Google Sheets...")
    response = sheet_write_data(headers, SHEET_ID, ga_data)

    if response.status == 200
        println("Successfully wrote data to Google Sheet.")
    else
        println("Error writing data to Google Sheet.")
        println("Response status: $(response.status)")
        println("Response body: $(String(response.body))")
    end
end

if abspath(PROGRAM_FILE) == @__FILE__
    main()
end
