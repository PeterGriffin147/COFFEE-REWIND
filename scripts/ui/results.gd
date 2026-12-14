extends VBoxContainer

const Phase := preload("res://scripts/systems/game_phase.gd")

func present(stats: RefCounted) -> void:
	var clock := preload("res://scripts/systems/run_statistics.gd")
	$Summary.text = "COMPLETION TIME\n%s\n\nDEATHS  %d     JUMPS  %d" % [
		clock.format_time(stats.outbound + stats.returning), stats.deaths, stats.jumps]
	$Details.text = "OUTBOUND  %s\nRETURN  %s\nCHECKPOINT RESTARTS  %d" % [
		clock.format_time(stats.outbound), clock.format_time(stats.returning), stats.restarts]
	$Beans.text = "OUTBOUND BEANS: %d/%d    RETURN BEANS: %d/%d\nTOTAL BEANS: %d/%d" % [
		stats.count_beans(Phase.Stage.OUTBOUND), stats.outbound_total,
		stats.count_beans(Phase.Stage.RETURN), stats.return_total, stats.beans.size(), stats.bean_total]
	if stats.bean_total > 0 and stats.beans.size() == stats.bean_total:
		$Beans.text += "\nALL GOLDEN BEANS COLLECTED!"
