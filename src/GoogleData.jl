module GoogleData

using GoogleCloud
using HTTP
using JSON3
using JSON
using DataFrames
using OrderedCollections

export ga_session, ga_extract, Sheet_GET_data, sheet_write_data

function ga_session(session)
    auth = authorize(session)
    headers = Dict{String, String}(
        "Authorization" => "$(auth[:token_type]) $(auth[:access_token])"
    )
    return headers
end

function ga_extract(session, id, Start_date, End_date, metrics, Dimensions)
    headers = session

    query_metrics = join(metrics, ",ga:")
    query_dimensions = join(Dimensions, ",ga:")
    url_get_data = "https://www.googleapis.com/analytics/v3/data/ga?ids=ga:" *
        id * "&start-date=" *
        Start_date * "&end-date=" *
        End_date * "&metrics=ga:" * query_metrics *
        "&dimensions=ga:" * query_dimensions

    requisicao_report = HTTP.request("GET", url_get_data, headers)
    tabela = String(requisicao_report.body)
    tabela = JSON3.read(tabela)

    if haskey(tabela, :rows)
        tabela = tabela[:rows]
    else
        return DataFrame()
    end

    coltabela = vcat(Dimensions, metrics)
    df = DataFrame()

    for i in coltabela
        df[!, Symbol(i)] = String[]
    end

    for i in tabela
        push!(df, i)
    end
    return df
end

function Sheet_GET_data(headers, sheet_id, sheet_range)
    url = "https://sheets.googleapis.com/v4/spreadsheets/" * sheet_id * "/values/" * sheet_range

    requisicao_sheet = HTTP.request("GET", url, headers)

    sheet = String(requisicao_sheet.body)
    tabela = JSON3.read(sheet)
    tabela = tabela.values

    df = DataFrame()

    if !isempty(tabela)
        for i in tabela[1]
            df[!, Symbol(i)] = String[]
        end

        for i in 2:length(tabela)
            push!(df, tabela[i])
        end
    end
    return df
end

function to_sheet_col(n::Int)
    s = ""
    while n > 0
        n, r = divrem(n - 1, 26)
        s = string(Char('A' + r)) * s
    end
    return s
end

function sheet_write_data(headers, sheet_id, data::DataFrame, sheet_name="Sheet1")
    ncols = size(data, 2)
    end_col = to_sheet_col(ncols)
    range = "'$sheet_name'!A1:" * end_col * string(1 + size(data, 1))

    url = "https://sheets.googleapis.com/v4/spreadsheets/" * sheet_id * "/values/" * range * "?valueInputOption=RAW"

    values = [names(data)]
    for i in 1:size(data, 1)
        push!(values, [string(c) for c in data[i, :]])
    end

    body = OrderedDict(
        "range" => range,
        "majorDimension" => "ROWS",
        "values" => values
    )

    stringdata = JSON.json(body)

    return HTTP.request("PUT", url, headers, stringdata)
end

end
