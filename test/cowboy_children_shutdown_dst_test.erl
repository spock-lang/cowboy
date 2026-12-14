-module(cowboy_children_shutdown_dst_test).
-include_lib("eunit/include/eunit.hrl").

shutdown_infinity_and_stray_exit_test() ->
    Self = self(),
    Child = spawn(fun() ->
        process_flag(trap_exit, true),
        Self ! {ready, self()},
        receive {'EXIT', _, shutdown} -> ok after 500 -> ok end
    end),
    receive {ready, Child} -> ok after 500 -> ?assert(false) end,
    C0 = cowboy_children:init(),
    C1 = cowboy_children:up(C0, Child, 1, infinity),
    C2 = cowboy_children:shutdown(C1, 1),
    {ok, undefined, _C3} = cowboy_children:down(C2, Child),
    Child2 = spawn(fun() ->
        process_flag(trap_exit, true),
        Self ! {ready2, self()},
        receive {'EXIT', _, shutdown} -> timer:sleep(5), Self ! {'EXIT', self(), shutdown} after 500 -> ok end
    end),
    receive {ready2, Child2} -> ok after 500 -> ?assert(false) end,
    StrayPid = spawn(fun() -> ok end),
    Self ! {'EXIT', StrayPid, normal},
    C4 = cowboy_children:up(cowboy_children:init(), Child2, 2, infinity),
    ?assertEqual(ok, cowboy_children:terminate(C4)).
