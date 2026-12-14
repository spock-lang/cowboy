-module(cowboy_decompress_h_buffer_dst_test).
-include_lib("eunit/include/eunit.hrl").
-export([init/3, data/4, info/3, terminate/3, early_error/5]).

init(_StreamID, _Req, _Opts) -> {[], undefined}.
data(_StreamID, _IsFin, Data, State) ->
    Prev = case get(captured_chunks) of undefined -> []; L -> L end,
    put(captured_chunks, [Data | Prev]),
    {[], State}.
info(_StreamID, _Info, State) -> {[], State}.
terminate(_StreamID, _Reason, _State) -> ok.
early_error(_StreamID, _Reason, _PartialReq, Resp, _Opts) -> Resp.

disabled_decompress_must_clear_buffer_test() ->
    put(captured_chunks, []),
    Req = #{headers => #{<<"content-encoding">> => <<"gzip">>}, method => <<"POST">>, ref => test_ref},
    Opts = #{stream_handlers => [cowboy_decompress_h, ?MODULE]},
    {_, S0} = cowboy_decompress_h:init(1, Req, Opts),
    {_, S1} = cowboy_decompress_h:data(1, nofin, <<"AAA">>, S0),
    {_, S2} = cowboy_decompress_h:info(1, {set_options, #{decompress_enabled => false}}, S1),
    {_, S3} = cowboy_decompress_h:data(1, nofin, <<"BBB">>, S2),
    {_, S4} = cowboy_decompress_h:data(1, fin, <<"CCC">>, S3),
    ok = cowboy_decompress_h:terminate(1, normal, S4),
    Captured = iolist_to_binary(lists:reverse(get(captured_chunks))),
    ?assertEqual(<<"AAABBBCCC">>, Captured).
