using System;
using System.Diagnostics;
using System.IO;
using System.Threading;

namespace DeskPill
{
    // A session-local signal has no message payload and wakes only on an explicit relaunch.
    public sealed class InstanceActivation : IDisposable
    {
        readonly EventWaitHandle signal;
        readonly RegisteredWaitHandle listener;
        int disposed;
        public InstanceActivation(string name, Action activate)
        {
            signal = new EventWaitHandle(false, EventResetMode.AutoReset, name);
            listener = ThreadPool.RegisterWaitForSingleObject(signal, delegate {
                if (Interlocked.CompareExchange(ref disposed, 0, 0) == 0) activate();
            }, null, Timeout.Infinite, false);
        }
        public static bool TrySignal(string name, int timeoutMs)
        {
            var elapsed = Stopwatch.StartNew();
            do {
                try { using (var existing = EventWaitHandle.OpenExisting(name)) return existing.Set(); }
                catch (WaitHandleCannotBeOpenedException) { }
                catch (UnauthorizedAccessException) { return false; }
                catch (IOException) { return false; }
                if (elapsed.ElapsedMilliseconds >= timeoutMs) return false;
                Thread.Sleep(25);
            } while (true);
        }
        public void Dispose()
        {
            if (Interlocked.Exchange(ref disposed, 1) != 0) return;
            listener.Unregister(null);
            signal.Dispose();
        }
    }
}
