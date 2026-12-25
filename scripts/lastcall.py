import lldb,sys
def run(debugger, command, result, d):
    debugger.SetAsync(False); t=debugger.GetSelectedTarget(); bp=t.BreakpointCreateByName(command.strip()); p=t.LaunchSimple(None,None,None)
    n=0
    while p.GetState()==lldb.eStateStopped and n<2:
        th=p.GetSelectedThread(); f=th.GetFrameAtIndex(0); fn=f.GetFunctionName(); last=[]; bp.SetEnabled(False)
        if th.GetStopReason()!=lldb.eStopReasonBreakpoint: print("stop",th.GetStopDescription(100)); break
        while True:
            f=th.GetFrameAtIndex(0)
            if f.GetFunctionName()!=fn: break
            i=t.ReadInstructions(f.GetPCAddress(),1).GetInstructionAtIndex(0)
            if i.GetMnemonic(t).startswith('call'): last.append(i.GetComment(t) or i.GetOperands(t))
            th.StepInstruction(True)
        print("HIT",n,"rax",th.GetFrameAtIndex(0).FindRegister("al").GetValue(),"of",th.GetFrameAtIndex(0).GetFunctionName(),"\n   ","\n    ".join(x[:110] for x in last)); n+=1; bp.SetEnabled(True); p.Continue()
    p.Kill()
def __lldb_init_module(d,_): d.HandleCommand('command script add -f lastcall.run lastcall')
