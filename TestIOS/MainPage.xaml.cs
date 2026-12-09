namespace TestIOS;

public partial class MainPage : ContentPage
{
	int count;

	public MainPage()
	{
		InitializeComponent();
		PlatformLabel.Text = $"{DeviceInfo.Platform} {DeviceInfo.VersionString} • {DeviceInfo.Model} • v{AppInfo.VersionString} ({AppInfo.BuildString})";
	}

	void OnCounterClicked(object? sender, EventArgs e)
	{
		count++;
		CounterBtn.Text = $"Đã bấm {count} lần";
		SemanticScreenReader.Announce(CounterBtn.Text);
	}
}
