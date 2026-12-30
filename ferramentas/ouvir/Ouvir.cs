// O "ouvido" do jogo: recebe pedaços de voz gravados pelo POR-CARIA e devolve o texto, em português ou inglês.
// Tudo no próprio computador, nada vai para a internet. Dois reconhecedores ouvem ao mesmo tempo:
//   whisper.cpp (MIT): entende qualquer frase, como um tradutor de celular;
//   Vosk (Apache 2.0) com a lista do jogo: bom nas frases bem curtas. Sozinho, também serve de reserva se o outro não abrir.
// Uso: ouvir.exe <pt|en>. Entrada, uma linha cada: a lista do jogo (json), a dica do whisper (texto com os nomes) e
// depois, por fala, o caminho de um arquivo .pcm (16 bits, mono, 16 kHz).
// Saída: "PRONTO|whisper" ou "PRONTO|vosk" e, por fala, "OUVI|frase|leitura com a lista (json)".
// Fecha sozinho quando o jogo fecha (a entrada acaba). Compilar: ferramentas/ouvir/montar.py
using System;
using System.Diagnostics;
using System.IO;
using System.Runtime.InteropServices;
using System.Text;
using System.Threading.Tasks;

static class Ouvir {
	const string V = "libvosk.dll", W = "whisper.dll";
	const CallingConvention C = CallingConvention.Cdecl;
	[DllImport(V, CallingConvention = C)] static extern void vosk_set_log_level(int n);
	[DllImport(V, CallingConvention = C)] static extern IntPtr vosk_model_new(byte[] pasta);
	[DllImport(V, CallingConvention = C)] static extern IntPtr vosk_recognizer_new(IntPtr m, float hz);
	[DllImport(V, CallingConvention = C)] static extern IntPtr vosk_recognizer_new_grm(IntPtr m, float hz, byte[] lista);
	[DllImport(V, CallingConvention = C)] static extern void vosk_recognizer_set_words(IntPtr r, int sim);
	[DllImport(V, CallingConvention = C)] static extern int vosk_recognizer_accept_waveform(IntPtr r, byte[] d, int n);
	[DllImport(V, CallingConvention = C)] static extern IntPtr vosk_recognizer_final_result(IntPtr r);
	[DllImport(V, CallingConvention = C)] static extern IntPtr vosk_recognizer_result(IntPtr r);

	// whisper.cpp b5907 (include/whisper.h). As estruturas grandes vão por ponteiro, como o Windows de 64 bits faz.
	[DllImport("ggml.dll", CallingConvention = C)] static extern void ggml_backend_load_all_from_path(byte[] pasta);
	[DllImport(W, CallingConvention = C)] static extern IntPtr whisper_context_default_params_by_ref();
	[DllImport(W, CallingConvention = C)] static extern IntPtr whisper_init_from_file_with_params(byte[] arq, IntPtr par);
	[DllImport(W, CallingConvention = C)] static extern IntPtr whisper_full_default_params_by_ref(int modo);
	[DllImport(W, CallingConvention = C)] static extern void whisper_free_params(IntPtr p);
	[DllImport(W, CallingConvention = C)] static extern int whisper_full(IntPtr ctx, IntPtr par, float[] x, int n);
	[DllImport(W, CallingConvention = C)] static extern int whisper_full_n_segments(IntPtr ctx);
	[DllImport(W, CallingConvention = C)] static extern IntPtr whisper_full_get_segment_text(IntPtr ctx, int i);
	[DllImport(W, CallingConvention = C)] static extern float whisper_full_get_segment_no_speech_prob(IntPtr ctx, int i);
	[UnmanagedFunctionPointer(C)] delegate void Log(int n, IntPtr t, IntPtr d);
	[DllImport(W, CallingConvention = C)] static extern void whisper_log_set(Log f, IntPtr d);
	static readonly Log mudo = (n, t, d) => { };

	[StructLayout(LayoutKind.Sequential)] struct Par {   // começo de whisper_full_params
		public int modo, linhas, passado, de, dura;
		public byte traduz, sem_passado, sem_tempo, um_so, p1, p2, p3, p4, t1;
		public float t2, t3; public int t4; public byte t5; public int maximo; public byte d1; public int tamanho; public byte d2;
		public IntPtr regex, dica; public byte repete_dica; public IntPtr fichas; public int n_fichas;
		public IntPtr lingua; public byte detecta, sem_vazio, sem_ruido;
		public float temp, t6, t7, temp_sobe;
	}

	static string Tudo(IntPtr p) {
		int n = 0;
		while (Marshal.ReadByte(p, n) != 0) n++;
		var b = new byte[n];
		Marshal.Copy(p, b, 0, n);
		return Encoding.UTF8.GetString(b);
	}

	static IntPtr Texto(string s) {
		var b = Encoding.UTF8.GetBytes(s + "\0");
		var p = Marshal.AllocHGlobal(b.Length);
		Marshal.Copy(b, 0, p, b.Length);
		return p;
	}

	static string Campo(string s) {   // {"text" : "boa noite"} -> boa noite
		int k = s.IndexOf("\"text\"");
		if (k < 0) return "";
		int a = s.IndexOf('"', s.IndexOf(':', k)) + 1;
		return s.Substring(a, s.IndexOf('"', a) - a);
	}

	static IntPtr ctx, dica, lingua;
	static int linhas = 2;
	static readonly int nucleos = Environment.ProcessorCount;   // com 12 ou mais compara várias hipóteses por frase (erro com chiado: 44% → 34%)

	static IntPtr Abre(string arq) {
		return File.Exists(arq) ? whisper_init_from_file_with_params(Encoding.UTF8.GetBytes(arq + "\0"), whisper_context_default_params_by_ref()) : IntPtr.Zero;
	}

	static string Frase(byte[] d) {
		var x = new float[d.Length / 2];
		for (int i = 0; i < x.Length; i++) x[i] = BitConverter.ToInt16(d, i * 2) / 32768f;
		var p = whisper_full_default_params_by_ref(nucleos >= 12 ? 1 : 0);
		var q = (Par)Marshal.PtrToStructure(p, typeof(Par));
		q.linhas = linhas; q.sem_passado = 1; q.sem_tempo = 1; q.um_so = 1; q.sem_ruido = 1;
		q.p1 = q.p2 = q.p3 = q.p4 = 0;
		q.maximo = 48; q.temp_sobe = 0;                       // não tenta de novo: melhor rápido que perfeito
		q.tamanho = Math.Min(1500, Math.Max(AC, x.Length / 320 + 128));   // só ouve o tamanho da fala (50 por segundo)
		q.dica = dica; q.lingua = lingua;
		Marshal.StructureToPtr(q, p, false);
		var s = "";
		if (whisper_full(ctx, p, x, x.Length) == 0)
			for (int i = 0; i < whisper_full_n_segments(ctx); i++)
				if (whisper_full_get_segment_no_speech_prob(ctx, i) < 0.6f) s += Tudo(whisper_full_get_segment_text(ctx, i));
		whisper_free_params(p);
		return s.Replace("|", " ").Replace("\n", " ").Trim();
	}

	static int AC = 768;

	static void Main(string[] args) {
		var utf = new UTF8Encoding(false);
		var entra = new StreamReader(Console.OpenStandardInput(), utf);
		var sai = new StreamWriter(Console.OpenStandardOutput(), utf) { AutoFlush = true, NewLine = "\n" };
		try {
			Directory.SetCurrentDirectory(AppDomain.CurrentDomain.BaseDirectory);
			Process.GetCurrentProcess().PriorityClass = ProcessPriorityClass.BelowNormal;   // o jogo vem primeiro
			string lin = args.Length > 0 ? args[0] : "pt";
			if (args.Length > 1) AC = int.Parse(args[1]);
			string lista = entra.ReadLine() ?? "[]", nomes = entra.ReadLine() ?? "";
			linhas = Math.Max(2, Math.Min(6, nucleos / 2));
			try {
				whisper_log_set(mudo, IntPtr.Zero);
				ggml_backend_load_all_from_path(Encoding.UTF8.GetBytes(".\0"));
				ctx = nucleos >= 8 ? Abre("whisper-small.bin") : IntPtr.Zero;   // computador simples: o modelo menor
				if (ctx == IntPtr.Zero) ctx = Abre("whisper-base.bin");
				dica = Texto(nomes);
				lingua = Texto(lin);
				if (ctx != IntPtr.Zero) Frase(new byte[32000]);   // esquenta
			} catch (DllNotFoundException) { } catch (EntryPointNotFoundException) { } catch (BadImageFormatException) { }

			IntPtr livre = IntPtr.Zero, curta = IntPtr.Zero;
			vosk_set_log_level(-1);
			var modelo = vosk_model_new(Encoding.UTF8.GetBytes(lin == "en" ? "modelo_en\0" : "modelo\0"));   // caminho relativo: aceita usuário com acento no nome
			if (modelo != IntPtr.Zero) {
				if (ctx == IntPtr.Zero) livre = vosk_recognizer_new(modelo, 16000f);
				curta = vosk_recognizer_new_grm(modelo, 16000f, utf.GetBytes(lista + "\0"));
				if (curta != IntPtr.Zero) vosk_recognizer_set_words(curta, 1);
			}
			if (ctx == IntPtr.Zero && livre == IntPtr.Zero) { sai.WriteLine("ERRO|modelo"); return; }
			sai.WriteLine("PRONTO|" + (ctx != IntPtr.Zero ? "whisper" : "vosk"));
			string arq;
			while ((arq = entra.ReadLine()) != null) {
				string t = "", j = "";
				try {
					var d = File.ReadAllBytes(arq.Trim());
					File.Delete(arq.Trim());
					var w = ctx != IntPtr.Zero ? Task.Factory.StartNew(() => Frase(d)) : null;
					if (curta != IntPtr.Zero) {   // fala comprida pode sair em duas partes: fica a primeira, que tem o nome e o pedido
						string a = vosk_recognizer_accept_waveform(curta, d, d.Length) == 1 ? Tudo(vosk_recognizer_result(curta)) : "";
						string b = Tudo(vosk_recognizer_final_result(curta));
						j = a.Contains("\"result\"") ? a : b;
					}
					if (w != null) t = w.Result;
					else {
						if (vosk_recognizer_accept_waveform(livre, d, d.Length) == 1) t = Campo(Tudo(vosk_recognizer_result(livre))) + " ";
						t += Campo(Tudo(vosk_recognizer_final_result(livre)));
					}
				} catch (IOException) { }
				sai.WriteLine("OUVI|" + t.Trim() + "|" + j.Replace("\r", "").Replace("\n", " "));
			}
		} catch (Exception e) { sai.WriteLine("ERRO|" + e.GetType().Name); }
	}
}
