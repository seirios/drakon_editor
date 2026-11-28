
namespace eval ui {

variable tmp_file "/tmp/drakon_text.[ pid ]"

variable term_pid <bad-term_pid>
variable term_box <bad-term_box>
variable term_window ""
variable term_callback ""
variable term_olduserdata ""

proc create_termbox { w } {
	variable tmp_file
	variable term_pid

	set term_cmd "vim"

	set ncol 80
	set nrow 30

	# 8x16 character cell + 1 px border
	set width  [ expr {  8 * $ncol + 4 } ]
	set height [ expr { 16 * $nrow + 4 } ]

	frame $w -container 1
	$w configure -width $width -height $height
	set win_id [ scan [ winfo id $w ] %x ]
	set term_pid [ exec st -ai -g ${ncol}x${nrow}+0+0 -w $win_id $term_cmd $tmp_file & ]

	return $w
}

proc term_destroy { } {
	variable tmp_file
	variable term_pid
	variable term_window
	variable term_callback
	variable term_olduserdata

	# If we quit the window without exiting the editor, do nothing
	# Else, we quit the editor, kill fails and we update the text
	if { [ catch { exec kill $term_pid } foo ] } {
		# Read temp file
		set access [ list RDONLY ]
		if { [ catch { open $tmp_file $access } fid ] } {
			puts stderr "Error: $fid"
			return
		}
		set new_value [ read $fid ]
		close $fid

		set new_wo_trail [ string trimright $new_value ]
		$term_callback $term_olduserdata $new_wo_trail

		destroy $term_window
		set term_window <bad-term_window>
	}

	set term_pid <bad-term_pid>
	file delete $tmp_file
}

proc term_init { window data } {
	variable term_window
	variable term_callback
	variable term_olduserdata
	variable term_box
	variable term_pid
	
	set term_window $window
	set title [ lindex $data 0 ]
	set userinput [ lindex $data 1 ]
	set term_callback [ lindex $data 2 ]
	set term_olduserdata [ lindex $data 3 ]
	
	wm title $window $title
	
	set term_box [ create_termbox $window.term ]
	bind $term_box <Destroy> ui::term_destroy

	pack $term_box -side top -fill both -expand yes
}

proc term_window { title old callback data } {
	variable tmp_file
	variable term_box

        # Create temp file with contents
	set access [ list RDWR CREAT EXCL TRUNC ]
	set perm 0600
	if { [ catch { open $tmp_file $access $perm } fid ] } {
		puts stderr "Error: $fid"
		return
	}
	puts $fid $old
	close $fid

	modal_window .term_window term_init [ list $title $old $callback $data ] .
	focus $term_box
}

}
