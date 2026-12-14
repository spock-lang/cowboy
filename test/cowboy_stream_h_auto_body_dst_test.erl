-module(cowboy_stream_h_auto_body_dst_test).
-include_lib("eunit/include/eunit.hrl").
-export([execute/2]).

execute(Req, Env) ->
    receive stop -> {ok, Req, Env} after 500 -> {ok, Req, Env} end.

auto_mode_tracks_body_length_and_fin_test() ->
    Req = #{ref => test_ref, version => 'HTTP/1.1', headers => #{}},
    Opts = #{stream_handlers => [cowboy_stream_h], middlewares => [?MODULE]},
    {[{spawn, Pid, _}|_], S0} = cowboy_stream_h:init(1, Req, Opts),
    try
        Ref1 = make_ref(),
        {_, S1} = cowboy_stream_h:info(1, {read_body, self(), Ref1, auto, infinity}, S0),
        {_, S2} = cowboy_stream_h:data(1, nofin, <<"hello">>, S1),
        receive {request_body, Ref1, nofin, <<"hello">>} -> ok after 200 -> ?assert(false) end,
        Ref2 = make_ref(),
        {_, S3} = cowboy_stream_h:info(1, {read_body, self(), Ref2, auto, infinity}, S2),
        {_, S4} = cowboy_stream_h:data(1, fin, <<"world!">>, S3),
        GotLen = receive {request_body, Ref2, fin, BodyLen, <<"world!">>} -> BodyLen after 200 -> -1 end,
        ?assertEqual(11, GotLen),
        Ref3 = make_ref(),
        {_, S5} = cowboy_stream_h:info(1, {read_body, self(), Ref3, auto, infinity}, S4),
        GotAfterFin = receive {request_body, Ref3, fin, Len3, <<>>} -> {ok, Len3} after 100 -> timeout end,
        ?assertEqual({ok, 11}, GotAfterFin),
        ok = cowboy_stream_h:terminate(1, normal, S5)
    after
        unlink(Pid),
        exit(Pid, kill)
    end.
