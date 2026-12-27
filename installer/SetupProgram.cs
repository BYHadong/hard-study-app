using System;
using System.Collections.Generic;
using System.ComponentModel;
using System.Diagnostics;
using System.Drawing;
using System.IO;
using System.IO.Compression;
using System.Reflection;
using System.Runtime.InteropServices;
using System.Security.Principal;
using System.Text;
using System.Threading;
using System.Windows.Forms;
using Microsoft.Win32;

namespace HardStudySetup
{
    internal static class AppInfo
    {
        public const string AppName = "Hard Study App";
        public const string AppFolderName = "HardStudyApp";
        public const string DisplayVersion = "1.0.1";
        public const string Publisher = "BYHadong";
        public const string ExeName = "hard_study_app.exe";
        public const string UninstallKeyPath = @"Software\Microsoft\Windows\CurrentVersion\Uninstall\HardStudyApp";
        public const string PayloadResourceName = "HardStudyApp.payload.zip";

        // Campus Physics Lab Palette
        public static readonly Color Canvas = Color.FromArgb(238, 242, 246);      // #EEF2F6
        public static readonly Color Surface = Color.FromArgb(255, 255, 255);     // #FFFFFF
        public static readonly Color Ink = Color.FromArgb(15, 23, 42);            // #0F172A
        public static readonly Color Muted = Color.FromArgb(71, 85, 105);         // #475569
        public static readonly Color Primary = Color.FromArgb(29, 78, 216);       // #1D4ED8
        public static readonly Color Emerald = Color.FromArgb(5, 150, 105);       // #059669
        public static readonly Color Amber = Color.FromArgb(180, 83, 9);          // #B45309
        public static readonly Color Border = Color.FromArgb(203, 213, 225);      // #CBD5E1
    }

    internal static class Program
    {
        [STAThread]
        private static int Main(string[] args)
        {
            bool silent = false;
            bool uninstall = false;
            bool noRegister = false;
            bool autoInstall = false;
            bool createDesktop = true;
            bool createStartMenu = true;
            bool launchAfter = true;
            bool selfTest = false;
            string customDir = null;

            for (int i = 0; i < args.Length; i++)
            {
                string a = args[i] ?? string.Empty;
                string lower = a.ToLowerInvariant();
                if (lower == "--silent" || lower == "/silent" || lower == "/s")
                {
                    silent = true;
                }
                else if (lower == "--uninstall" || lower == "/uninstall")
                {
                    uninstall = true;
                }
                else if (lower == "--no-register")
                {
                    noRegister = true;
                }
                else if (lower == "--auto-install")
                {
                    autoInstall = true;
                }
                else if (lower == "--no-desktop")
                {
                    createDesktop = false;
                }
                else if (lower == "--no-startmenu")
                {
                    createStartMenu = false;
                }
                else if (lower == "--no-launch")
                {
                    launchAfter = false;
                }
                else if (lower == "--self-test")
                {
                    selfTest = true;
                }
                else if (lower.StartsWith("--dir="))
                {
                    customDir = TrimQuotes(a.Substring(6));
                }
                else if (lower == "--dir" && i + 1 < args.Length)
                {
                    customDir = TrimQuotes(args[++i]);
                }
            }

            if (selfTest)
            {
                return RunSelfTest();
            }

            string defaultDir = InstallerEngine.GetDefaultInstallDir();

            if (uninstall)
            {
                string targetDir = string.IsNullOrWhiteSpace(customDir) ? GetInstalledDir(defaultDir) : customDir;
                if (silent)
                {
                    InstallerEngine.Uninstall(targetDir, false);
                    return 0;
                }

                DialogResult res = MessageBox.Show(
                    string.Format("{0} v{1} 프로그램을 제거하시겠습니까?\n\n경로: {2}", AppInfo.AppName, AppInfo.DisplayVersion, targetDir),
                    AppInfo.AppName + " 제거",
                    MessageBoxButtons.YesNo,
                    MessageBoxIcon.Question
                );
                if (res == DialogResult.Yes)
                {
                    InstallerEngine.Uninstall(targetDir, true);
                    MessageBox.Show(AppInfo.AppName + " 제거가 완료되었습니다.", AppInfo.AppName + " 제거", MessageBoxButtons.OK, MessageBoxIcon.Information);
                }
                return 0;
            }

            if (silent)
            {
                string targetDir = string.IsNullOrWhiteSpace(customDir)
                    ? defaultDir
                    : InstallerEngine.NormalizeInstallDir(customDir, false);
                try
                {
                    InstallerEngine.Install(
                        targetDir,
                        !noRegister && createDesktop,
                        !noRegister && createStartMenu,
                        !noRegister,
                        null
                    );
                    return 0;
                }
                catch (Exception ex)
                {
                    try
                    {
                        string logPath = Path.Combine(Path.GetTempPath(), "hard_study_setup_error.log");
                        File.WriteAllText(logPath, ex.ToString());
                    }
                    catch { }
                    return 1;
                }
            }

            Application.EnableVisualStyles();
            Application.SetCompatibleTextRenderingDefault(false);
            string initialDir = string.IsNullOrWhiteSpace(customDir) ? defaultDir : customDir;
            Application.Run(new SetupForm(initialDir, autoInstall, createDesktop, createStartMenu, launchAfter));
            return 0;
        }

        private static int RunSelfTest()
        {
            List<string> failures = new List<string>();

            AssertEqual(
                "NormalizeInstallDir(D:\\Program Files)",
                @"D:\Program Files\HardStudyApp",
                InstallerEngine.NormalizeInstallDir(@"D:\Program Files", false),
                failures
            );
            AssertEqual(
                "NormalizeInstallDir(C:\\Program Files (x86))",
                @"C:\Program Files (x86)\HardStudyApp",
                InstallerEngine.NormalizeInstallDir(@"C:\Program Files (x86)", false),
                failures
            );
            AssertEqual(
                "NormalizeInstallDir(D:\\)",
                @"D:\HardStudyApp",
                InstallerEngine.NormalizeInstallDir(@"D:\", false),
                failures
            );
            AssertEqual(
                "NormalizeInstallDir(D:\\Program Files\\HardStudyApp)",
                @"D:\Program Files\HardStudyApp",
                InstallerEngine.NormalizeInstallDir(@"D:\Program Files\HardStudyApp", false),
                failures
            );
            AssertEqual(
                "NormalizeInstallDir(D:\\Program Files\\Hard Study App)",
                @"D:\Program Files\Hard Study App",
                InstallerEngine.NormalizeInstallDir(@"D:\Program Files\Hard Study App", false),
                failures
            );
            AssertEqual(
                "NormalizeInstallDir(quoted D:\\Program Files\\)",
                @"D:\Program Files\HardStudyApp",
                InstallerEngine.NormalizeInstallDir("\"D:\\Program Files\\\"", false),
                failures
            );

            if (!InstallerEngine.IsProtectedOrRootDirectory(@"D:\Program Files"))
            {
                failures.Add("IsProtectedOrRootDirectory(D:\\Program Files) expected true");
            }
            if (!InstallerEngine.IsProtectedOrRootDirectory(@"D:\"))
            {
                failures.Add("IsProtectedOrRootDirectory(D:\\) expected true");
            }
            if (!InstallerEngine.IsProtectedOrRootDirectory(@"C:\Windows"))
            {
                failures.Add("IsProtectedOrRootDirectory(C:\\Windows) expected true");
            }
            if (InstallerEngine.IsProtectedOrRootDirectory(@"D:\Program Files\HardStudyApp"))
            {
                failures.Add("IsProtectedOrRootDirectory(D:\\Program Files\\HardStudyApp) expected false");
            }

            if (failures.Count > 0)
            {
                Console.Error.WriteLine("SELF_TEST_FAILED:");
                for (int i = 0; i < failures.Count; i++)
                {
                    Console.Error.WriteLine(" - " + failures[i]);
                }
                return 1;
            }

            Console.WriteLine("SELF_TEST_OK");
            return 0;
        }

        private static void AssertEqual(string label, string expected, string actual, List<string> failures)
        {
            if (!string.Equals(expected, actual, StringComparison.OrdinalIgnoreCase))
            {
                failures.Add(string.Format("{0}: expected '{1}' but got '{2}'", label, expected, actual));
            }
        }

        private static string TrimQuotes(string val)
        {
            if (string.IsNullOrEmpty(val)) return string.Empty;
            return val.Trim().Trim('"');
        }

        private static string GetInstalledDir(string fallback)
        {
            try
            {
                using (RegistryKey key = Registry.CurrentUser.OpenSubKey(AppInfo.UninstallKeyPath))
                {
                    if (key != null)
                    {
                        object loc = key.GetValue("InstallLocation");
                        if (loc != null && !string.IsNullOrWhiteSpace(loc.ToString()))
                        {
                            return loc.ToString();
                        }
                    }
                }
            }
            catch { }
            return fallback;
        }
    }

    internal static class InstallerEngine
    {
        private static readonly string[] SharedFolderNames = new string[]
        {
            "Program Files",
            "Program Files (x86)",
            "Programs",
            "ProgramData",
            "Windows",
            "System32",
            "Users",
            "Desktop",
            "Downloads",
            "Documents"
        };

        private static readonly string[] KnownAppRootFiles = new string[]
        {
            "hard_study_app.exe",
            "Uninstall.exe",
            "flutter_windows.dll",
            "flutter_tts_plugin.dll",
            "speech_to_text_windows_plugin.dll"
        };

        public static string GetDefaultInstallDir()
        {
            return Path.Combine(
                Environment.GetFolderPath(Environment.SpecialFolder.LocalApplicationData),
                "Programs",
                AppInfo.AppFolderName
            );
        }

        public static string NormalizeInstallDir(string rawPath, bool forceSubfolderOnNonEmpty)
        {
            if (string.IsNullOrWhiteSpace(rawPath))
            {
                return GetDefaultInstallDir();
            }

            string cleaned = rawPath.Trim().Trim('"');
            string full;
            try
            {
                full = Path.GetFullPath(cleaned);
            }
            catch
            {
                full = cleaned;
            }

            string trimmedNoSep = full.TrimEnd(Path.DirectorySeparatorChar, Path.AltDirectorySeparatorChar);
            string root = null;
            try
            {
                root = Path.GetPathRoot(full);
            }
            catch { }

            string rootNoSep = string.IsNullOrEmpty(root)
                ? string.Empty
                : root.TrimEnd(Path.DirectorySeparatorChar, Path.AltDirectorySeparatorChar);

            bool isDriveRoot = !string.IsNullOrEmpty(rootNoSep) &&
                string.Equals(trimmedNoSep, rootNoSep, StringComparison.OrdinalIgnoreCase);

            if (isDriveRoot)
            {
                string driveRoot = rootNoSep + Path.DirectorySeparatorChar;
                return Path.Combine(driveRoot, AppInfo.AppFolderName);
            }

            string leaf = string.Empty;
            try
            {
                leaf = Path.GetFileName(trimmedNoSep);
            }
            catch { }

            if (string.Equals(leaf, AppInfo.AppFolderName, StringComparison.OrdinalIgnoreCase) ||
                string.Equals(leaf, AppInfo.AppName, StringComparison.OrdinalIgnoreCase))
            {
                return trimmedNoSep;
            }

            try
            {
                if (File.Exists(Path.Combine(trimmedNoSep, AppInfo.ExeName)))
                {
                    return trimmedNoSep;
                }
            }
            catch { }

            if (IsSharedFolderName(leaf))
            {
                return Path.Combine(trimmedNoSep, AppInfo.AppFolderName);
            }

            if (forceSubfolderOnNonEmpty)
            {
                try
                {
                    if (Directory.Exists(trimmedNoSep) && Directory.GetFileSystemEntries(trimmedNoSep).Length > 0)
                    {
                        return Path.Combine(trimmedNoSep, AppInfo.AppFolderName);
                    }
                }
                catch { }
            }

            return trimmedNoSep;
        }

        public static bool IsProtectedOrRootDirectory(string dir)
        {
            if (string.IsNullOrWhiteSpace(dir)) return true;

            string full;
            try
            {
                full = Path.GetFullPath(dir.Trim().Trim('"'));
            }
            catch
            {
                return true;
            }

            string trimmedNoSep = full.TrimEnd(Path.DirectorySeparatorChar, Path.AltDirectorySeparatorChar);
            string root = null;
            try
            {
                root = Path.GetPathRoot(full);
            }
            catch { }

            string rootNoSep = string.IsNullOrEmpty(root)
                ? string.Empty
                : root.TrimEnd(Path.DirectorySeparatorChar, Path.AltDirectorySeparatorChar);

            if (string.IsNullOrEmpty(trimmedNoSep) ||
                (!string.IsNullOrEmpty(rootNoSep) && string.Equals(trimmedNoSep, rootNoSep, StringComparison.OrdinalIgnoreCase)))
            {
                return true;
            }

            string leaf = string.Empty;
            try
            {
                leaf = Path.GetFileName(trimmedNoSep);
            }
            catch { }

            return IsSharedFolderName(leaf);
        }

        private static bool IsSharedFolderName(string leaf)
        {
            if (string.IsNullOrEmpty(leaf)) return false;
            for (int i = 0; i < SharedFolderNames.Length; i++)
            {
                if (string.Equals(leaf, SharedFolderNames[i], StringComparison.OrdinalIgnoreCase))
                {
                    return true;
                }
            }
            return false;
        }

        public static bool IsAdministrator()
        {
            try
            {
                using (WindowsIdentity identity = WindowsIdentity.GetCurrent())
                {
                    WindowsPrincipal principal = new WindowsPrincipal(identity);
                    return principal.IsInRole(WindowsBuiltInRole.Administrator);
                }
            }
            catch
            {
                return false;
            }
        }

        public static bool ProbeDirectoryWritable(string targetDir)
        {
            if (string.IsNullOrWhiteSpace(targetDir)) return false;

            string full;
            try
            {
                full = Path.GetFullPath(targetDir.Trim().Trim('"'));
            }
            catch
            {
                return false;
            }

            string existingDir = full;
            List<string> dirsToCreate = new List<string>();
            while (!Directory.Exists(existingDir))
            {
                string parent = Path.GetDirectoryName(existingDir);
                if (string.IsNullOrEmpty(parent) || string.Equals(parent, existingDir, StringComparison.OrdinalIgnoreCase))
                {
                    return false;
                }
                dirsToCreate.Add(existingDir);
                existingDir = parent;
            }

            string probeFile = null;
            try
            {
                if (dirsToCreate.Count > 0)
                {
                    Directory.CreateDirectory(full);
                }
                probeFile = Path.Combine(full, ".hardstudy_write_probe_" + Guid.NewGuid().ToString("N") + ".tmp");
                using (FileStream fs = new FileStream(probeFile, FileMode.CreateNew, FileAccess.Write, FileShare.None))
                {
                    fs.WriteByte(0x01);
                }
                File.Delete(probeFile);
                probeFile = null;

                // Clean up empty directories created strictly for probing
                for (int i = 0; i < dirsToCreate.Count; i++)
                {
                    string d = dirsToCreate[i];
                    try
                    {
                        if (Directory.Exists(d) && Directory.GetFileSystemEntries(d).Length == 0)
                        {
                            Directory.Delete(d, false);
                        }
                    }
                    catch { }
                }
                return true;
            }
            catch
            {
                if (probeFile != null)
                {
                    try { if (File.Exists(probeFile)) File.Delete(probeFile); } catch { }
                }
                return false;
            }
        }

        public static string GetDriveRootFallback(string targetDir)
        {
            try
            {
                string full = Path.GetFullPath(targetDir);
                string root = Path.GetPathRoot(full);
                if (!string.IsNullOrEmpty(root))
                {
                    return Path.Combine(root, AppInfo.AppFolderName);
                }
            }
            catch { }
            return GetDefaultInstallDir();
        }

        public static string FindMainExecutable(string installDir)
        {
            string preferred = Path.Combine(installDir, AppInfo.ExeName);
            if (File.Exists(preferred)) return preferred;

            if (Directory.Exists(installDir))
            {
                string[] exes = Directory.GetFiles(installDir, "*.exe", SearchOption.TopDirectoryOnly);
                for (int i = 0; i < exes.Length; i++)
                {
                    string name = Path.GetFileName(exes[i]);
                    if (!name.Equals("Uninstall.exe", StringComparison.OrdinalIgnoreCase) &&
                        !name.StartsWith("HardStudyApp-Setup", StringComparison.OrdinalIgnoreCase))
                    {
                        return exes[i];
                    }
                }
            }
            return preferred;
        }

        private static void StopRunningAppProcesses()
        {
            try
            {
                Process[] procs = Process.GetProcessesByName("hard_study_app");
                for (int i = 0; i < procs.Length; i++)
                {
                    try
                    {
                        procs[i].Kill();
                        procs[i].WaitForExit(3000);
                    }
                    catch { }
                    finally
                    {
                        procs[i].Dispose();
                    }
                }
            }
            catch { }
        }

        private static void ClearAttributesIfExists(string path)
        {
            try
            {
                if (File.Exists(path))
                {
                    FileAttributes attrs = File.GetAttributes(path);
                    if ((attrs & (FileAttributes.ReadOnly | FileAttributes.Hidden | FileAttributes.System)) != 0)
                    {
                        File.SetAttributes(path, FileAttributes.Normal);
                    }
                }
            }
            catch { }
        }

        public static void Install(
            string targetDir,
            bool createDesktopShortcut,
            bool createStartMenuShortcut,
            bool registerUninstall,
            Action<int, string> progressCallback
        )
        {
            if (string.IsNullOrWhiteSpace(targetDir))
                throw new ArgumentException("설치 경로가 비어 있습니다.");

            if (progressCallback != null) progressCallback(3, "실행 중인 앱 종료 확인 중...");
            StopRunningAppProcesses();

            if (progressCallback != null) progressCallback(6, "설치 폴더 준비 중...");
            Directory.CreateDirectory(targetDir);

            Assembly asm = Assembly.GetExecutingAssembly();
            using (Stream resStream = asm.GetManifestResourceStream(AppInfo.PayloadResourceName))
            {
                if (resStream == null)
                    throw new InvalidOperationException("내장된 설치 페이로드 리소스를 찾을 수 없습니다: " + AppInfo.PayloadResourceName);

                using (ZipArchive archive = new ZipArchive(resStream, ZipArchiveMode.Read))
                {
                    int total = archive.Entries.Count;
                    int done = 0;
                    string fullTargetRoot = Path.GetFullPath(targetDir).TrimEnd(Path.DirectorySeparatorChar, Path.AltDirectorySeparatorChar) + Path.DirectorySeparatorChar;

                    foreach (ZipArchiveEntry entry in archive.Entries)
                    {
                        string relative = entry.FullName.Replace('/', Path.DirectorySeparatorChar);
                        string destinationPath = Path.GetFullPath(Path.Combine(targetDir, relative));

                        // Guard against Zip Slip
                        if (!destinationPath.StartsWith(fullTargetRoot, StringComparison.OrdinalIgnoreCase))
                            continue;

                        if (string.IsNullOrEmpty(entry.Name))
                        {
                            Directory.CreateDirectory(destinationPath);
                        }
                        else
                        {
                            string parentDir = Path.GetDirectoryName(destinationPath);
                            if (!string.IsNullOrEmpty(parentDir))
                                Directory.CreateDirectory(parentDir);

                            ClearAttributesIfExists(destinationPath);
                            entry.ExtractToFile(destinationPath, true);
                        }

                        done++;
                        if (progressCallback != null && total > 0)
                        {
                            int pct = 10 + (int)((done * 75.0) / total);
                            progressCallback(pct, string.Format("파일 압축 해제 중... ({0}/{1})", done, total));
                        }
                    }
                }
            }

            if (progressCallback != null) progressCallback(88, "제거 프로그램(Uninstall.exe) 복사 중...");
            string selfPath = Application.ExecutablePath;
            string uninstallExePath = Path.Combine(targetDir, "Uninstall.exe");
            if (!string.Equals(Path.GetFullPath(selfPath), Path.GetFullPath(uninstallExePath), StringComparison.OrdinalIgnoreCase))
            {
                ClearAttributesIfExists(uninstallExePath);
                File.Copy(selfPath, uninstallExePath, true);
            }

            string mainExePath = FindMainExecutable(targetDir);

            if (createDesktopShortcut || createStartMenuShortcut)
            {
                if (progressCallback != null) progressCallback(93, "바로가기 생성 중...");
            }

            if (createDesktopShortcut)
            {
                string desktopLink = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory), AppInfo.AppName + ".lnk");
                CreateShortcut(desktopLink, mainExePath, targetDir, "Hard Study App v" + AppInfo.DisplayVersion);
            }

            if (createStartMenuShortcut)
            {
                string startMenuDir = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.Programs), AppInfo.AppName);
                Directory.CreateDirectory(startMenuDir);
                string startLink = Path.Combine(startMenuDir, AppInfo.AppName + ".lnk");
                CreateShortcut(startLink, mainExePath, targetDir, "Hard Study App v" + AppInfo.DisplayVersion);
                string uninstLink = Path.Combine(startMenuDir, AppInfo.AppName + " 제거.lnk");
                CreateShortcut(uninstLink, uninstallExePath, targetDir, "Remove Hard Study App", "--uninstall");
            }

            if (registerUninstall)
            {
                if (progressCallback != null) progressCallback(97, "Windows 프로그램 목록 등록 중...");
                RegisterUninstallEntry(targetDir, uninstallExePath, mainExePath);
            }

            if (progressCallback != null) progressCallback(100, "설치가 완료되었습니다.");
        }

        public static void Uninstall(string targetDir, bool scheduleSelfDelete)
        {
            StopRunningAppProcesses();

            try
            {
                string desktopLink = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.DesktopDirectory), AppInfo.AppName + ".lnk");
                if (File.Exists(desktopLink)) File.Delete(desktopLink);
            }
            catch { }

            try
            {
                string startMenuDir = Path.Combine(Environment.GetFolderPath(Environment.SpecialFolder.Programs), AppInfo.AppName);
                if (Directory.Exists(startMenuDir)) Directory.Delete(startMenuDir, true);
            }
            catch { }

            try
            {
                Registry.CurrentUser.DeleteSubKeyTree(AppInfo.UninstallKeyPath, false);
            }
            catch { }

            if (!Directory.Exists(targetDir)) return;

            if (IsProtectedOrRootDirectory(targetDir))
            {
                // Safety guard: NEVER recursively delete a drive root or shared system/user folder.
                for (int i = 0; i < KnownAppRootFiles.Length; i++)
                {
                    string f = Path.Combine(targetDir, KnownAppRootFiles[i]);
                    try
                    {
                        if (File.Exists(f))
                        {
                            ClearAttributesIfExists(f);
                            File.Delete(f);
                        }
                    }
                    catch { }
                }
                return;
            }

            if (scheduleSelfDelete)
            {
                try
                {
                    ProcessStartInfo psi = new ProcessStartInfo();
                    psi.FileName = "cmd.exe";
                    psi.Arguments = string.Format("/c ping 127.0.0.1 -n 3 > nul & rmdir /s /q \"{0}\"", targetDir);
                    psi.WindowStyle = ProcessWindowStyle.Hidden;
                    psi.CreateNoWindow = true;
                    Process.Start(psi);
                }
                catch { }
            }
            else
            {
                try
                {
                    Directory.Delete(targetDir, true);
                }
                catch { }
            }
        }

        private static void RegisterUninstallEntry(string targetDir, string uninstallExePath, string mainExePath)
        {
            long totalBytes = 0;
            try
            {
                string[] files = Directory.GetFiles(targetDir, "*", SearchOption.AllDirectories);
                for (int i = 0; i < files.Length; i++)
                {
                    totalBytes += new FileInfo(files[i]).Length;
                }
            }
            catch { }

            int sizeKb = (int)(totalBytes / 1024L);

            using (RegistryKey key = Registry.CurrentUser.CreateSubKey(AppInfo.UninstallKeyPath))
            {
                if (key == null) return;
                key.SetValue("DisplayName", AppInfo.AppName, RegistryValueKind.String);
                key.SetValue("DisplayVersion", AppInfo.DisplayVersion, RegistryValueKind.String);
                key.SetValue("Publisher", AppInfo.Publisher, RegistryValueKind.String);
                key.SetValue("InstallLocation", targetDir, RegistryValueKind.String);
                key.SetValue("DisplayIcon", mainExePath, RegistryValueKind.String);
                key.SetValue("UninstallString", "\"" + uninstallExePath + "\" --uninstall", RegistryValueKind.String);
                key.SetValue("QuietUninstallString", "\"" + uninstallExePath + "\" --uninstall --silent", RegistryValueKind.String);
                key.SetValue("NoModify", 1, RegistryValueKind.DWord);
                key.SetValue("NoRepair", 1, RegistryValueKind.DWord);
                if (sizeKb > 0)
                {
                    key.SetValue("EstimatedSize", sizeKb, RegistryValueKind.DWord);
                }
            }
        }

        private static void CreateShortcut(string shortcutPath, string targetExe, string workDir, string description)
        {
            CreateShortcut(shortcutPath, targetExe, workDir, description, string.Empty);
        }

        private static void CreateShortcut(string shortcutPath, string targetExe, string workDir, string description, string arguments)
        {
            object shell = null;
            object shortcut = null;
            try
            {
                Type shellType = Type.GetTypeFromProgID("WScript.Shell");
                if (shellType == null) return;
                shell = Activator.CreateInstance(shellType);
                shortcut = shellType.InvokeMember("CreateShortcut", BindingFlags.InvokeMethod, null, shell, new object[] { shortcutPath });
                Type scType = shortcut.GetType();
                scType.InvokeMember("TargetPath", BindingFlags.SetProperty, null, shortcut, new object[] { targetExe });
                scType.InvokeMember("WorkingDirectory", BindingFlags.SetProperty, null, shortcut, new object[] { workDir });
                scType.InvokeMember("Description", BindingFlags.SetProperty, null, shortcut, new object[] { description });
                if (!string.IsNullOrEmpty(arguments))
                {
                    scType.InvokeMember("Arguments", BindingFlags.SetProperty, null, shortcut, new object[] { arguments });
                }
                scType.InvokeMember("Save", BindingFlags.InvokeMethod, null, shortcut, null);
            }
            catch { }
            finally
            {
                if (shortcut != null) Marshal.ReleaseComObject(shortcut);
                if (shell != null) Marshal.ReleaseComObject(shell);
            }
        }
    }

    internal class SetupForm : Form
    {
        private TextBox _pathBox;
        private Label _hintLabel;
        private Button _browseBtn;
        private CheckBox _desktopChk;
        private CheckBox _startMenuChk;
        private CheckBox _launchChk;
        private ProgressBar _progressBar;
        private Label _statusLabel;
        private Button _installBtn;
        private Button _cancelBtn;
        private bool _isInstalled;
        private bool _autoInstall;
        private string _installedDir;

        public SetupForm(string defaultDir, bool autoInstall, bool createDesktop, bool createStartMenu, bool launchAfter)
        {
            _installedDir = defaultDir;
            _autoInstall = autoInstall;
            InitializeUi(defaultDir, createDesktop, createStartMenu, launchAfter);
            this.Shown += OnFormShown;
        }

        private void OnFormShown(object sender, EventArgs e)
        {
            if (_autoInstall && !_isInstalled)
            {
                _autoInstall = false;
                OnInstallClick(this, EventArgs.Empty);
            }
        }

        private void InitializeUi(string defaultDir, bool createDesktop, bool createStartMenu, bool launchAfter)
        {
            this.Text = "Hard Study App v" + AppInfo.DisplayVersion + " 설치 마법사";
            this.Size = new Size(560, 434);
            this.FormBorderStyle = FormBorderStyle.FixedDialog;
            this.MaximizeBox = false;
            this.StartPosition = FormStartPosition.CenterScreen;
            this.BackColor = AppInfo.Canvas;
            this.Font = new Font("Malgun Gothic", 9.5f, FontStyle.Regular);
            try
            {
                Icon assocIcon = Icon.ExtractAssociatedIcon(Application.ExecutablePath);
                if (assocIcon != null)
                {
                    this.Icon = assocIcon;
                }
            }
            catch { }

            // Header Card
            Panel header = new Panel();
            header.Dock = DockStyle.Top;
            header.Height = 84;
            header.BackColor = AppInfo.Surface;
            header.Paint += delegate(object s, PaintEventArgs e)
            {
                using (Pen p = new Pen(AppInfo.Border, 1))
                {
                    e.Graphics.DrawLine(p, 0, header.Height - 1, header.Width, header.Height - 1);
                }
            };

            Label mark = new Label();
            mark.Text = "HS";
            mark.Font = new Font("Consolas", 13f, FontStyle.Bold);
            mark.ForeColor = Color.White;
            mark.BackColor = AppInfo.Primary;
            mark.TextAlign = ContentAlignment.MiddleCenter;
            mark.Bounds = new Rectangle(22, 20, 42, 42);

            Label title = new Label();
            title.Text = "Hard Study App v" + AppInfo.DisplayVersion + " 설치 마법사";
            title.Font = new Font("Malgun Gothic", 13f, FontStyle.Bold);
            title.ForeColor = AppInfo.Ink;
            title.AutoSize = true;
            title.Location = new Point(78, 18);

            Label sub = new Label();
            sub.Text = "독립 출처 3곳+ 교차 검증 · 로컬 Ollama 학습 게이트키퍼 (Windows x64)";
            sub.Font = new Font("Malgun Gothic", 9f, FontStyle.Regular);
            sub.ForeColor = AppInfo.Muted;
            sub.AutoSize = true;
            sub.Location = new Point(79, 46);

            header.Controls.Add(mark);
            header.Controls.Add(title);
            header.Controls.Add(sub);

            // Content Card
            Panel bodyCard = new Panel();
            bodyCard.BackColor = AppInfo.Surface;
            bodyCard.Bounds = new Rectangle(20, 102, 504, 222);
            bodyCard.Paint += delegate(object s, PaintEventArgs e)
            {
                using (Pen p = new Pen(AppInfo.Border, 1))
                {
                    e.Graphics.DrawRectangle(p, 0, 0, bodyCard.Width - 1, bodyCard.Height - 1);
                }
            };

            Label pathLabel = new Label();
            pathLabel.Text = "설치 위치";
            pathLabel.Font = new Font("Malgun Gothic", 9.5f, FontStyle.Bold);
            pathLabel.ForeColor = AppInfo.Ink;
            pathLabel.AutoSize = true;
            pathLabel.Location = new Point(18, 16);

            _pathBox = new TextBox();
            _pathBox.Text = defaultDir;
            _pathBox.Bounds = new Rectangle(18, 40, 382, 26);
            _pathBox.TextChanged += OnPathTextChanged;

            _browseBtn = new Button();
            _browseBtn.Text = "찾아보기...";
            _browseBtn.Bounds = new Rectangle(408, 38, 78, 28);
            _browseBtn.FlatStyle = FlatStyle.Flat;
            _browseBtn.FlatAppearance.BorderColor = AppInfo.Border;
            _browseBtn.BackColor = AppInfo.Canvas;
            _browseBtn.Click += OnBrowse;

            _hintLabel = new Label();
            _hintLabel.Text = string.Empty;
            _hintLabel.Font = new Font("Malgun Gothic", 8.2f, FontStyle.Regular);
            _hintLabel.ForeColor = AppInfo.Amber;
            _hintLabel.AutoSize = false;
            _hintLabel.Bounds = new Rectangle(18, 70, 468, 20);

            _desktopChk = new CheckBox();
            _desktopChk.Text = "바탕화면에 바로가기 만들기 (Hard Study App.lnk)";
            _desktopChk.Checked = createDesktop;
            _desktopChk.AutoSize = true;
            _desktopChk.ForeColor = AppInfo.Ink;
            _desktopChk.Location = new Point(18, 96);

            _startMenuChk = new CheckBox();
            _startMenuChk.Text = "시작 메뉴에 바로가기 만들기";
            _startMenuChk.Checked = createStartMenu;
            _startMenuChk.AutoSize = true;
            _startMenuChk.ForeColor = AppInfo.Ink;
            _startMenuChk.Location = new Point(18, 121);

            _launchChk = new CheckBox();
            _launchChk.Text = "설치 완료 후 Hard Study App 바로 실행";
            _launchChk.Checked = launchAfter;
            _launchChk.AutoSize = true;
            _launchChk.ForeColor = AppInfo.Ink;
            _launchChk.Location = new Point(18, 146);

            _progressBar = new ProgressBar();
            _progressBar.Bounds = new Rectangle(18, 178, 468, 14);
            _progressBar.Minimum = 0;
            _progressBar.Maximum = 100;
            _progressBar.Value = 0;

            _statusLabel = new Label();
            _statusLabel.Text = "준비 완료 — '설치 시작' 버튼을 눌러주세요.";
            _statusLabel.Font = new Font("Malgun Gothic", 8.5f, FontStyle.Regular);
            _statusLabel.ForeColor = AppInfo.Muted;
            _statusLabel.AutoSize = false;
            _statusLabel.Bounds = new Rectangle(18, 196, 468, 18);

            bodyCard.Controls.Add(pathLabel);
            bodyCard.Controls.Add(_pathBox);
            bodyCard.Controls.Add(_browseBtn);
            bodyCard.Controls.Add(_hintLabel);
            bodyCard.Controls.Add(_desktopChk);
            bodyCard.Controls.Add(_startMenuChk);
            bodyCard.Controls.Add(_launchChk);
            bodyCard.Controls.Add(_progressBar);
            bodyCard.Controls.Add(_statusLabel);

            // Footer buttons
            _installBtn = new Button();
            _installBtn.Text = "설치 시작";
            _installBtn.Bounds = new Rectangle(304, 340, 114, 34);
            _installBtn.FlatStyle = FlatStyle.Flat;
            _installBtn.FlatAppearance.BorderSize = 0;
            _installBtn.BackColor = AppInfo.Primary;
            _installBtn.ForeColor = Color.White;
            _installBtn.Font = new Font("Malgun Gothic", 9.5f, FontStyle.Bold);
            _installBtn.Click += OnInstallClick;

            _cancelBtn = new Button();
            _cancelBtn.Text = "취소";
            _cancelBtn.Bounds = new Rectangle(428, 340, 96, 34);
            _cancelBtn.FlatStyle = FlatStyle.Flat;
            _cancelBtn.FlatAppearance.BorderColor = AppInfo.Border;
            _cancelBtn.BackColor = AppInfo.Surface;
            _cancelBtn.ForeColor = AppInfo.Ink;
            _cancelBtn.Click += delegate { this.Close(); };

            this.Controls.Add(header);
            this.Controls.Add(bodyCard);
            this.Controls.Add(_installBtn);
            this.Controls.Add(_cancelBtn);

            UpdatePathHint();
        }

        private void OnPathTextChanged(object sender, EventArgs e)
        {
            UpdatePathHint();
        }

        private void UpdatePathHint()
        {
            if (_hintLabel == null || _pathBox == null) return;
            string raw = _pathBox.Text.Trim();
            if (string.IsNullOrEmpty(raw))
            {
                _hintLabel.Text = string.Empty;
                return;
            }

            string normalized = InstallerEngine.NormalizeInstallDir(raw, false);
            bool looksProtected = normalized.IndexOf("Program Files", StringComparison.OrdinalIgnoreCase) >= 0 ||
                                  normalized.IndexOf("ProgramData", StringComparison.OrdinalIgnoreCase) >= 0 ||
                                  normalized.IndexOf("\\Windows", StringComparison.OrdinalIgnoreCase) >= 0;

            if (looksProtected && !InstallerEngine.IsAdministrator())
            {
                _hintLabel.ForeColor = AppInfo.Amber;
                _hintLabel.Text = "안내: 이 경로는 설치 시작 시 관리자 권한(UAC) 요청이 필요할 수 있습니다.";
            }
            else if (!string.Equals(raw.TrimEnd('\\', '/'), normalized.TrimEnd('\\', '/'), StringComparison.OrdinalIgnoreCase))
            {
                _hintLabel.ForeColor = AppInfo.Muted;
                _hintLabel.Text = "실제 설치 경로: " + normalized;
            }
            else
            {
                _hintLabel.Text = string.Empty;
            }
        }

        private void OnBrowse(object sender, EventArgs e)
        {
            using (FolderBrowserDialog fbd = new FolderBrowserDialog())
            {
                fbd.Description = "Hard Study App을 설치할 폴더를 선택하세요.";
                fbd.SelectedPath = _pathBox.Text;
                if (fbd.ShowDialog(this) == DialogResult.OK)
                {
                    _pathBox.Text = InstallerEngine.NormalizeInstallDir(fbd.SelectedPath, true);
                }
            }
        }

        private bool TryRelaunchElevated(string targetDir)
        {
            StringBuilder sb = new StringBuilder();
            sb.Append("--auto-install ");
            sb.Append("--dir=\"").Append(targetDir).Append("\"");
            if (!_desktopChk.Checked) sb.Append(" --no-desktop");
            if (!_startMenuChk.Checked) sb.Append(" --no-startmenu");
            if (!_launchChk.Checked) sb.Append(" --no-launch");

            ProcessStartInfo psi = new ProcessStartInfo();
            psi.FileName = Application.ExecutablePath;
            psi.Arguments = sb.ToString();
            psi.UseShellExecute = true;
            psi.Verb = "runas";

            try
            {
                Process.Start(psi);
                return true;
            }
            catch (Win32Exception)
            {
                return false;
            }
        }

        private void OnInstallClick(object sender, EventArgs e)
        {
            if (_isInstalled)
            {
                if (_launchChk.Checked)
                {
                    string exe = InstallerEngine.FindMainExecutable(_installedDir);
                    if (File.Exists(exe))
                    {
                        try
                        {
                            ProcessStartInfo psi = new ProcessStartInfo(exe);
                            psi.WorkingDirectory = _installedDir;
                            Process.Start(psi);
                        }
                        catch { }
                    }
                }
                this.Close();
                return;
            }

            string rawDir = _pathBox.Text.Trim();
            if (string.IsNullOrEmpty(rawDir))
            {
                MessageBox.Show("설치 위치를 입력해 주세요.", AppInfo.AppName, MessageBoxButtons.OK, MessageBoxIcon.Warning);
                return;
            }

            string targetDir = InstallerEngine.NormalizeInstallDir(rawDir, true);
            if (!string.Equals(rawDir.TrimEnd('\\', '/'), targetDir.TrimEnd('\\', '/'), StringComparison.OrdinalIgnoreCase))
            {
                _pathBox.Text = targetDir;
            }

            bool writable = InstallerEngine.ProbeDirectoryWritable(targetDir);
            if (!writable)
            {
                if (!InstallerEngine.IsAdministrator())
                {
                    DialogResult elevateRes = MessageBox.Show(
                        string.Format(
                            "선택한 폴더에 쓸 수 없습니다.\n\n경로: {0}\n\n관리자 권한(UAC)으로 다시 실행하여 설치하시겠습니까?\n('아니오'를 누르면 기본 사용자 폴더로 변경 안내)",
                            targetDir
                        ),
                        AppInfo.AppName + " — 권한 필요",
                        MessageBoxButtons.YesNo,
                        MessageBoxIcon.Warning
                    );

                    if (elevateRes == DialogResult.Yes)
                    {
                        if (TryRelaunchElevated(targetDir))
                        {
                            this.Close();
                            return;
                        }
                    }

                    string defaultDir = InstallerEngine.GetDefaultInstallDir();
                    DialogResult fallbackRes = MessageBox.Show(
                        string.Format(
                            "관리자 권한 실행이 취소되었거나 거부되었습니다.\n\n권한이 필요 없는 기본 사용자 폴더에 설치하시겠습니까?\n\n{0}",
                            defaultDir
                        ),
                        AppInfo.AppName,
                        MessageBoxButtons.YesNo,
                        MessageBoxIcon.Question
                    );
                    if (fallbackRes == DialogResult.Yes)
                    {
                        targetDir = defaultDir;
                        _pathBox.Text = targetDir;
                    }
                    else
                    {
                        return;
                    }
                }
                else
                {
                    string driveFallback = InstallerEngine.GetDriveRootFallback(targetDir);
                    if (!InstallerEngine.ProbeDirectoryWritable(driveFallback))
                    {
                        driveFallback = InstallerEngine.GetDefaultInstallDir();
                    }

                    DialogResult fallbackRes = MessageBox.Show(
                        string.Format(
                            "선택한 경로({0})는 Windows 시스템(TrustedInstaller) 보안 정책으로 인해 관리자 권한으로도 쓸 수 없습니다.\n\n대신 아래 경로에 설치하시겠습니까?\n\n{1}",
                            targetDir,
                            driveFallback
                        ),
                        AppInfo.AppName + " — 경로 쓰기 불가",
                        MessageBoxButtons.YesNo,
                        MessageBoxIcon.Warning
                    );
                    if (fallbackRes == DialogResult.Yes)
                    {
                        targetDir = driveFallback;
                        _pathBox.Text = targetDir;
                    }
                    else
                    {
                        return;
                    }
                }
            }

            _installedDir = targetDir;
            bool createDesktop = _desktopChk.Checked;
            bool createStartMenu = _startMenuChk.Checked;

            _installBtn.Enabled = false;
            _cancelBtn.Enabled = false;
            _browseBtn.Enabled = false;
            _pathBox.Enabled = false;
            _desktopChk.Enabled = false;
            _startMenuChk.Enabled = false;

            Thread worker = new Thread(delegate()
            {
                try
                {
                    InstallerEngine.Install(targetDir, createDesktop, createStartMenu, true, delegate(int pct, string msg)
                    {
                        this.BeginInvoke(new Action(delegate()
                        {
                            _progressBar.Value = Math.Max(0, Math.Min(100, pct));
                            _statusLabel.Text = msg;
                        }));
                    });

                    this.BeginInvoke(new Action(delegate()
                    {
                        _isInstalled = true;
                        _statusLabel.ForeColor = AppInfo.Emerald;
                        _statusLabel.Text = "✓ 설치가 완료되었습니다! '완료'를 눌러 마법사를 닫으세요.";
                        _installBtn.BackColor = AppInfo.Emerald;
                        _installBtn.Text = "완료";
                        _installBtn.Enabled = true;
                        _cancelBtn.Text = "닫기";
                        _cancelBtn.Enabled = true;
                    }));
                }
                catch (Exception ex)
                {
                    this.BeginInvoke(new Action(delegate()
                    {
                        _statusLabel.ForeColor = Color.Firebrick;
                        _statusLabel.Text = "설치 중 오류가 발생했습니다.";
                        MessageBox.Show("설치 오류:\n" + ex.Message, AppInfo.AppName, MessageBoxButtons.OK, MessageBoxIcon.Error);
                        _installBtn.Enabled = true;
                        _cancelBtn.Enabled = true;
                        _browseBtn.Enabled = true;
                        _pathBox.Enabled = true;
                        _desktopChk.Enabled = true;
                        _startMenuChk.Enabled = true;
                    }));
                }
            });
            worker.IsBackground = true;
            worker.Start();
        }
    }
}
