-module(cowboy_compress_h_sendfile_eof_dst_test).
-include_lib("eunit/include/eunit.hrl").
-export([init/3, data/4, info/3, terminate/3, early_error/5]).

init(_StreamID, _Req, _Opts) -> {[], undefined}.
data(_StreamID, _IsFin, _Data, State) -> {[], State}.
info(_StreamID, {emit, Cmds}, State) -> {Cmds, State};
info(_StreamID, _Info, State) -> {[], State}.
terminate(_StreamID, _Reason, _State) -> ok.
early_error(_StreamID, _Reason, _PartialReq, Resp, _Opts) -> Resp.

sendfile_eof_must_not_crash_gzip_stream_test() ->
    Tmp = "/tmp/cowboy_sendfile_eof_test_" ++ integer_to_list(erlang:unique_integer([positive])),
    ok = file:write_file(Tmp, <<>>),
    try
        Req = #{headers => #{<<"accept-encoding">> => <<"gzip">>}, ref => test_ref},
        Opts = #{stream_handlers => [cowboy_compress_h, ?MODULE]},
        {_, S0} = cowboy_compress_h:init(1, Req, Opts),
        {_, S1} = cowboy_compress_h:info(1, {emit, [{headers, 200, #{}}]}, S0),
        {Cmds, S2} = cowboy_compress_h:info(1, {emit, [{data, fin, {sendfile, 0, 10, Tmp}}]}, S1),
        ok = cowboy_compress_h:terminate(1, normal, S2),
        ?assertMatch([{data, fin, _}], Cmds)
    after
        file:delete(Tmp)
    end.
