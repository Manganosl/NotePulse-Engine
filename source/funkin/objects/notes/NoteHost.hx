package funkin.objects.notes;

import funkin.game.modchart.ModManager;

interface NoteHost
{
	public function getSongSpeed():Float;
	public function getModManager():ModManager;
	public function getInitialCrochet():Float;
}
