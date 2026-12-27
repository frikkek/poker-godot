// O "ouvido" do jogo: recebe pedaços de voz gravados pelo POR-CARIA e devolve o texto em português.
// Tudo no próprio computador (Vosk, licença Apache 2.0); nada vai para a internet.
// Entrada (uma linha por fala): caminho de um arquivo .pcm (16 bits, mono, 16 kHz). Saída: "OUVI|texto".
// Fecha sozinho quando o jogo fecha (a entrada acaba).
// Compilar: ferramentas/ouvir/montar.py
using System;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;

static class Ouvir {
	const string DLL = "libvosk.dll";
	[DllImport(DLL, CallingConvention = CallingConvention.Cdecl)] static extern void vosk_set_log_level(int n);
	[DllImport(DLL, CallingConvention = CallingConvention.Cdecl)] static extern IntPtr vosk_model_new(byte[] pasta);
	[DllImport(DLL, CallingConvention = CallingConvention.Cdecl)] static extern IntPtr vosk_recognizer_new(IntPtr m, float hz);
	[DllImport(DLL, CallingConvention = CallingConvention.Cdecl)] static extern int vosk_recognizer_accept_waveform(IntPtr r, byte[] d, int n);
	[DllImport(DLL, CallingConvention = CallingConvention.Cdecl)] static extern IntPtr vosk_recognizer_final_result(IntPtr r);
	[DllImport(DLL, CallingConvention = CallingConvention.Cdecl)] static extern IntPtr vosk_recognizer_result(IntPtr r);

	static string Texto(IntPtr p) {   // {"text" : "boa noite"} -> boa noite
		int n = 0;
		while (Marshal.ReadByte(p, n) != 0) n++;
		var b = new byte[n];
		Marshal.Copy(p, b, 0, n);
		var s = Encoding.UTF8.GetString(b);
		int k = s.IndexOf("\"text\"");
		if (k < 0) return "";
		int a = s.IndexOf('"', s.IndexOf(':', k)) + 1;
		return s.Substring(a, s.IndexOf('"', a) - a);
	}

	static void Main() {
		var utf = new UTF8Encoding(false);
		var entra = new StreamReader(Console.OpenStandardInput(), utf);
		var sai = new StreamWriter(Console.OpenStandardOutput(), utf) { AutoFlush = true, NewLine = "\n" };
		try {
			Directory.SetCurrentDirectory(AppDomain.CurrentDomain.BaseDirectory);
			vosk_set_log_level(-1);
			var modelo = vosk_model_new(Encoding.UTF8.GetBytes("modelo\0"));   // caminho relativo: aceita usuário com acento no nome
			if (modelo == IntPtr.Zero) { sai.WriteLine("ERRO|modelo"); return; }
			var rec = vosk_recognizer_new(modelo, 16000f);
			sai.WriteLine("PRONTO");
			string arq;
			while ((arq = entra.ReadLine()) != null) {
				string t = "";
				try {
					var d = File.ReadAllBytes(arq.Trim());
					File.Delete(arq.Trim());
					if (vosk_recognizer_accept_waveform(rec, d, d.Length) == 1) t = Texto(vosk_recognizer_result(rec)) + " ";
					t += Texto(vosk_recognizer_final_result(rec));
				} catch (IOException) { }
				sai.WriteLine("OUVI|" + t.Trim());
			}
		} catch (Exception e) { sai.WriteLine("ERRO|" + e.GetType().Name); }
	}
}
