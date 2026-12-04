Macro "TripGenCross" (out_path, triprate_table, new_path, vtm_map, forecast, period, cross_class, base)

	RunMacro("TCB Init")

	//Open the VTM map and get the TAZ layer specs
	om1 = OpenMap(vtm_map, { })

	taz_layer_info = GetLayerInfo("Vermont TAZs")
	
	if forecast = 0 then do

		//Clear all working fields in the TAZ layer
		Opts = null
		Opts.Input.[Dataview Set] = {taz_layer_info[10] + "|" + taz_layer_info[11], taz_layer_info[11], }
		Opts.Global.Fields = {"[HBO_SD_P]","[HBO_LD_P]","[HBSHOP_SD_P]","[HBSHOP_LD_P]","[HBW_SD_P]", "[HBW_LD_P]","[TRUCK_P]","[HBW_SD_A]","[HBW_LD_A]","[HBSHOP_SD_A]","[HBSHOP_LD_A]","[HBO_SD_A]","[HBO_LD_A]","[TRUCK_A]","[NHB_SD_A]","[NHB_LD_A]","[NHB_SD_P]","[NHB_LD_P]","HBO_EF_P","HBO_EF_A","NHB_EF_A","NHB_EF_A","TRUCK_EF_P","TRUCK_EF_A"}
		Opts.Global.Method = "Value"
		Opts.Global.Parameter = null
		ret_value_filldat1 = RunMacro("TCB Run Operation", "Fill Dataview", Opts)
	
		//Open the HH Cross-Class Table to a view and read its fields into vectors
		HHXClassView = OpenTable("HHXClass","FFB", {cross_class,})
		hhxc_viewfs = GetFields("HHXClass", "All")
		hhxclass_view_vecs = GetDataVectors("HHXClass" + "|", hhxc_viewfs[1], )

		TripRate_View = OpenTable("Trip Rates","FFB", {triprate_table,})
		trate_viewfs = GetFields("Trip Rates", "All")
		trate_view_vecs = GetDataVectors("Trip Rates" + "|", trate_viewfs[1], )

		taz_viewfs = GetFields(taz_layer_info[11], "All")
		int_set = SelectByQuery("Internal", "Several", "Select * where [TAZ ID] < 930",)
		taz_view_vecs = GetDataVectors(taz_layer_info[11] + "|Internal", taz_viewfs[1], )
		
		nTAZs = taz_view_vecs[1].Length
		ntowns = hhxclass_view_vecs[1].Length
		nclasses = trate_view_vecs[1].Length

		dim hhs_class1[nTAZs], hhs_class2[nTAZs], hhs_class3[nTAZs], hhs_class4[nTAZs], hhs_class5[nTAZs], hhs_class6[nTAZs], hhs_class7[nTAZs], hhs_class8[nTAZs], hhs_class9[nTAZs], hhs_class10[nTAZs], hhs_class11[nTAZs], hhs_class12[nTAZs], hhs_class13[nTAZs], hbo_sd_p[nTAZs], hbo_ld_p[nTAZs], hbshop_sd_p[nTAZs], hbshop_ld_p[nTAZs], hbw_sd_p[nTAZs], hbw_ld_p[nTAZs]

		//Home-based trip production loop
		for x = 1 to nTAZs do
			for y = 1 to ntowns do
				if taz_view_vecs[6][x] = hhxclass_view_vecs[1][y] then do
					//Calculate hh totals for each of 13 cross-classification categories
					if base = 2010 then do 
						hhs_class1[x] = taz_view_vecs[18][x]*hhxclass_view_vecs[3][y]
						hhs_class2[x] = taz_view_vecs[18][x]*hhxclass_view_vecs[4][y]
						hhs_class3[x] = taz_view_vecs[18][x]*hhxclass_view_vecs[5][y]
						hhs_class4[x] = taz_view_vecs[18][x]*hhxclass_view_vecs[6][y]
						hhs_class5[x] = taz_view_vecs[18][x]*hhxclass_view_vecs[7][y]
						hhs_class6[x] = taz_view_vecs[18][x]*hhxclass_view_vecs[8][y]
						hhs_class7[x] = taz_view_vecs[18][x]*hhxclass_view_vecs[9][y]
						hhs_class8[x] = taz_view_vecs[18][x]*hhxclass_view_vecs[10][y]
						hhs_class9[x] = taz_view_vecs[18][x]*hhxclass_view_vecs[11][y]
						hhs_class10[x] = taz_view_vecs[18][x]*hhxclass_view_vecs[12][y]
						hhs_class11[x] = taz_view_vecs[18][x]*hhxclass_view_vecs[13][y]
						hhs_class12[x] = taz_view_vecs[18][x]*hhxclass_view_vecs[14][y]
						hhs_class13[x] = taz_view_vecs[18][x]*hhxclass_view_vecs[15][y]
						end
					else do
						hhs_class1[x] = taz_view_vecs[28][x]*hhxclass_view_vecs[3][y]
						hhs_class2[x] = taz_view_vecs[28][x]*hhxclass_view_vecs[4][y]
						hhs_class3[x] = taz_view_vecs[28][x]*hhxclass_view_vecs[5][y]
						hhs_class4[x] = taz_view_vecs[28][x]*hhxclass_view_vecs[6][y]
						hhs_class5[x] = taz_view_vecs[28][x]*hhxclass_view_vecs[7][y]
						hhs_class6[x] = taz_view_vecs[28][x]*hhxclass_view_vecs[8][y]
						hhs_class7[x] = taz_view_vecs[28][x]*hhxclass_view_vecs[9][y]
						hhs_class8[x] = taz_view_vecs[28][x]*hhxclass_view_vecs[10][y]
						hhs_class9[x] = taz_view_vecs[28][x]*hhxclass_view_vecs[11][y]
						hhs_class10[x] = taz_view_vecs[28][x]*hhxclass_view_vecs[12][y]
						hhs_class11[x] = taz_view_vecs[28][x]*hhxclass_view_vecs[13][y]
						hhs_class12[x] = taz_view_vecs[28][x]*hhxclass_view_vecs[14][y]
						hhs_class13[x] = taz_view_vecs[28][x]*hhxclass_view_vecs[15][y]
						end
					//Now calculate the home-based trip productions
					hbo_sd_p[x] = hhs_class1[x]*trate_view_vecs[3][1] + hhs_class2[x]*trate_view_vecs[3][2] + hhs_class3[x]*trate_view_vecs[3][3] + hhs_class4[x]*trate_view_vecs[3][4] + hhs_class5[x]*trate_view_vecs[3][5] + hhs_class6[x]*trate_view_vecs[3][6] + hhs_class7[x]*trate_view_vecs[3][7] + hhs_class8[x]*trate_view_vecs[3][8] + hhs_class9[x]*trate_view_vecs[3][9] + hhs_class10[x]*trate_view_vecs[3][10] + hhs_class11[x]*trate_view_vecs[3][11] + hhs_class12[x]*trate_view_vecs[3][12] + hhs_class13[x]*trate_view_vecs[3][13]

					hbo_ld_p[x] = hhs_class1[x]*trate_view_vecs[4][1] + hhs_class2[x]*trate_view_vecs[4][2] + hhs_class3[x]*trate_view_vecs[4][3] + hhs_class4[x]*trate_view_vecs[4][4] + hhs_class5[x]*trate_view_vecs[4][5] + hhs_class6[x]*trate_view_vecs[4][6] + hhs_class7[x]*trate_view_vecs[4][7] + hhs_class8[x]*trate_view_vecs[4][8] + hhs_class9[x]*trate_view_vecs[4][9] + hhs_class10[x]*trate_view_vecs[4][10] + hhs_class11[x]*trate_view_vecs[4][11] + hhs_class12[x]*trate_view_vecs[4][12] + hhs_class13[x]*trate_view_vecs[4][13]

					hbshop_sd_p[x] = hhs_class1[x]*trate_view_vecs[5][1] + hhs_class2[x]*trate_view_vecs[5][2] + hhs_class3[x]*trate_view_vecs[5][3] + hhs_class4[x]*trate_view_vecs[5][4] + hhs_class5[x]*trate_view_vecs[5][5] + hhs_class6[x]*trate_view_vecs[5][6] + hhs_class7[x]*trate_view_vecs[5][7] + hhs_class8[x]*trate_view_vecs[5][8] + hhs_class9[x]*trate_view_vecs[5][9] + hhs_class10[x]*trate_view_vecs[5][10] + hhs_class11[x]*trate_view_vecs[5][11] + hhs_class12[x]*trate_view_vecs[5][12] + hhs_class13[x]*trate_view_vecs[5][13]

					hbshop_ld_p[x] = hhs_class1[x]*trate_view_vecs[6][1] + hhs_class2[x]*trate_view_vecs[6][2] + hhs_class3[x]*trate_view_vecs[6][3] + hhs_class4[x]*trate_view_vecs[6][4] + hhs_class5[x]*trate_view_vecs[6][5] + hhs_class6[x]*trate_view_vecs[6][6] + hhs_class7[x]*trate_view_vecs[6][7] + hhs_class8[x]*trate_view_vecs[6][8] + hhs_class9[x]*trate_view_vecs[6][9] + hhs_class10[x]*trate_view_vecs[6][10] + hhs_class11[x]*trate_view_vecs[6][11] + hhs_class12[x]*trate_view_vecs[6][12] + hhs_class13[x]*trate_view_vecs[6][13]

					hbw_sd_p[x] = hhs_class1[x]*trate_view_vecs[7][1] + hhs_class2[x]*trate_view_vecs[7][2] + hhs_class3[x]*trate_view_vecs[7][3] + hhs_class4[x]*trate_view_vecs[7][4] + hhs_class5[x]*trate_view_vecs[7][5] + hhs_class6[x]*trate_view_vecs[7][6] + hhs_class7[x]*trate_view_vecs[7][7] + hhs_class8[x]*trate_view_vecs[7][8] + hhs_class9[x]*trate_view_vecs[7][9] + hhs_class10[x]*trate_view_vecs[7][10] + hhs_class11[x]*trate_view_vecs[7][11] + hhs_class12[x]*trate_view_vecs[7][12] + hhs_class13[x]*trate_view_vecs[7][13]

					hbw_ld_p[x] = hhs_class1[x]*trate_view_vecs[8][1] + hhs_class2[x]*trate_view_vecs[8][2] + hhs_class3[x]*trate_view_vecs[8][3] + hhs_class4[x]*trate_view_vecs[8][4] + hhs_class5[x]*trate_view_vecs[8][5] + hhs_class6[x]*trate_view_vecs[8][6] + hhs_class7[x]*trate_view_vecs[8][7] + hhs_class8[x]*trate_view_vecs[8][8] + hhs_class9[x]*trate_view_vecs[8][9] + hhs_class10[x]*trate_view_vecs[8][10] + hhs_class11[x]*trate_view_vecs[8][11] + hhs_class12[x]*trate_view_vecs[8][12] + hhs_class13[x]*trate_view_vecs[8][13]

					end
				end
			end

		hbw_sd_pvec = ArrayToVector(hbw_sd_p)
		hbw_ld_pvec = ArrayToVector(hbw_ld_p)
		hbshop_sd_pvec = ArrayToVector(hbshop_sd_p)
		hbshop_ld_pvec = ArrayToVector(hbshop_ld_p)
		hbo_sd_pvec = ArrayToVector(hbo_sd_p)
		hbo_ld_pvec = ArrayToVector(hbo_ld_p)

		SetDataVectors(taz_layer_info[11] + "|Internal", {{"[HBW_SD_P]", hbw_sd_pvec}, {"[HBW_LD_P]", hbw_ld_pvec}, {"[HBSHOP_SD_P]", hbshop_sd_pvec}, {"[HBSHOP_LD_P]", hbshop_ld_pvec}, {"[HBO_SD_P]", hbo_sd_pvec}, {"[HBO_LD_P]", hbo_ld_pvec}}, )
	
        //Close everything and void Options
        maps = GetMapNames()
        for i = 1 to maps.length do
            CloseMap(maps[i])
            end

        vws = GetViewNames()
        for i = 1 to vws.length do
            CloseView(vws[i])
            end
            
        Opts = null
		
		end
	
	else do
	
		//Clear all working fields in the TAZ layer
		Opts = null
		Opts.Input.[Dataview Set] = {taz_layer_info[10] + "|" + taz_layer_info[11], taz_layer_info[11], }
		Opts.Global.Fields = {"[HBO_SD_PFY]","[HBO_LD_PFY]","[HBSHOP_SD_PFY]","[HBSHOP_LD_PFY]","[HBW_SD_PFY]","[HBW_LD_PFY]","[HBW_SD_AFY]","[HBW_LD_AFY]","[HBSHOP_SD_AFY]","[HBSHOP_LD_AFY]","[HBO_SD_AFY]","[HBO_LD_AFY]","[TRUCK_AFY]","[NHB_SD_AFY]","[NHB_LD_AFY]","[NHB_SD_PFY]","[NHB_LD_PFY]","[TRUCK_PFY]","HBO_EF_PFY","HBO_EF_AFY","NHB_EF_PFY","NHB_EF_AFY","TRUCK_EF_PFY","TRUCK_EF_AFY"}
		Opts.Global.Method = "Value"
		Opts.Global.Parameter = null
		ret_value_filldat1 = RunMacro("TCB Run Operation", "Fill Dataview", Opts)

		//Open the HH Cross-Class Table to a view
		HHXClassView = OpenTable("HHXClass","FFB", {cross_class,})
		hhxc_viewfs = GetFields("HHXClass", "All")
		hhxclass_view_vecs = GetDataVectors("HHXClass" + "|", hhxc_viewfs[1], )

		TripRate_View = OpenTable("Trip Rates","FFB", {triprate_table,})
		trate_viewfs = GetFields("Trip Rates", "All")
		trate_view_vecs = GetDataVectors("Trip Rates" + "|", trate_viewfs[1], )

		taz_viewfs = GetFields(taz_layer_info[11], "All")
		int_set = SelectByQuery("Internal", "Several", "Select * where [TAZ ID] < 930",)
		taz_view_vecs = GetDataVectors(taz_layer_info[11] + "|Internal", taz_viewfs[1], )
		
		nTAZs = taz_view_vecs[1].Length
		ntowns = hhxclass_view_vecs[1].Length
		nclasses = trate_view_vecs[1].Length

		dim hhs_class1[nTAZs], hhs_class2[nTAZs], hhs_class3[nTAZs], hhs_class4[nTAZs], hhs_class5[nTAZs], hhs_class6[nTAZs], hhs_class7[nTAZs], hhs_class8[nTAZs], hhs_class9[nTAZs], hhs_class10[nTAZs], hhs_class11[nTAZs], hhs_class12[nTAZs], hhs_class13[nTAZs], hbo_sd_pfy[nTAZs], hbo_ld_pfy[nTAZs], hbshop_sd_pfy[nTAZs], hbshop_ld_pfy[nTAZs], hbw_sd_pfy[nTAZs], hbw_ld_pfy[nTAZs]
		
		//Home-based trip production loop
		for x = 1 to nTAZs do
			for y = 1 to ntowns do
				if taz_view_vecs[6][x] = hhxclass_view_vecs[1][y] then do

					//Calculate fy hh totals for each of 13 cross-classification categories
					hhs_class1[x] = taz_view_vecs[62][x]*hhxclass_view_vecs[3][y]
					hhs_class2[x] = taz_view_vecs[62][x]*hhxclass_view_vecs[4][y]
					hhs_class3[x] = taz_view_vecs[62][x]*hhxclass_view_vecs[5][y]
					hhs_class4[x] = taz_view_vecs[62][x]*hhxclass_view_vecs[6][y]
					hhs_class5[x] = taz_view_vecs[62][x]*hhxclass_view_vecs[7][y]
					hhs_class6[x] = taz_view_vecs[62][x]*hhxclass_view_vecs[8][y]
					hhs_class7[x] = taz_view_vecs[62][x]*hhxclass_view_vecs[9][y]
					hhs_class8[x] = taz_view_vecs[62][x]*hhxclass_view_vecs[10][y]
					hhs_class9[x] = taz_view_vecs[62][x]*hhxclass_view_vecs[11][y]
					hhs_class10[x] = taz_view_vecs[62][x]*hhxclass_view_vecs[12][y]
					hhs_class11[x] = taz_view_vecs[62][x]*hhxclass_view_vecs[13][y]
					hhs_class12[x] = taz_view_vecs[62][x]*hhxclass_view_vecs[14][y]
					hhs_class13[x] = taz_view_vecs[62][x]*hhxclass_view_vecs[15][y]

					//Now calculate the home-based trip productions
					hbo_sd_pfy[x] = hhs_class1[x]*trate_view_vecs[3][1] + hhs_class2[x]*trate_view_vecs[3][2] + hhs_class3[x]*trate_view_vecs[3][3] + hhs_class4[x]*trate_view_vecs[3][4] + hhs_class5[x]*trate_view_vecs[3][5] + hhs_class6[x]*trate_view_vecs[3][6] + hhs_class7[x]*trate_view_vecs[3][7] + hhs_class8[x]*trate_view_vecs[3][8] + hhs_class9[x]*trate_view_vecs[3][9] + hhs_class10[x]*trate_view_vecs[3][10] + hhs_class11[x]*trate_view_vecs[3][11] + hhs_class12[x]*trate_view_vecs[3][12] + hhs_class13[x]*trate_view_vecs[3][13]

					hbo_ld_pfy[x] = hhs_class1[x]*trate_view_vecs[4][1] + hhs_class2[x]*trate_view_vecs[4][2] + hhs_class3[x]*trate_view_vecs[4][3] + hhs_class4[x]*trate_view_vecs[4][4] + hhs_class5[x]*trate_view_vecs[4][5] + hhs_class6[x]*trate_view_vecs[4][6] + hhs_class7[x]*trate_view_vecs[4][7] + hhs_class8[x]*trate_view_vecs[4][8] + hhs_class9[x]*trate_view_vecs[4][9] + hhs_class10[x]*trate_view_vecs[4][10] + hhs_class11[x]*trate_view_vecs[4][11] + hhs_class12[x]*trate_view_vecs[4][12] + hhs_class13[x]*trate_view_vecs[4][13]

					hbshop_sd_pfy[x] = hhs_class1[x]*trate_view_vecs[5][1] + hhs_class2[x]*trate_view_vecs[5][2] + hhs_class3[x]*trate_view_vecs[5][3] + hhs_class4[x]*trate_view_vecs[5][4] + hhs_class5[x]*trate_view_vecs[5][5] + hhs_class6[x]*trate_view_vecs[5][6] + hhs_class7[x]*trate_view_vecs[5][7] + hhs_class8[x]*trate_view_vecs[5][8] + hhs_class9[x]*trate_view_vecs[5][9] + hhs_class10[x]*trate_view_vecs[5][10] + hhs_class11[x]*trate_view_vecs[5][11] + hhs_class12[x]*trate_view_vecs[5][12] + hhs_class13[x]*trate_view_vecs[5][13]

					hbshop_ld_pfy[x] = hhs_class1[x]*trate_view_vecs[6][1] + hhs_class2[x]*trate_view_vecs[6][2] + hhs_class3[x]*trate_view_vecs[6][3] + hhs_class4[x]*trate_view_vecs[6][4] + hhs_class5[x]*trate_view_vecs[6][5] + hhs_class6[x]*trate_view_vecs[6][6] + hhs_class7[x]*trate_view_vecs[6][7] + hhs_class8[x]*trate_view_vecs[6][8] + hhs_class9[x]*trate_view_vecs[6][9] + hhs_class10[x]*trate_view_vecs[6][10] + hhs_class11[x]*trate_view_vecs[6][11] + hhs_class12[x]*trate_view_vecs[6][12] + hhs_class13[x]*trate_view_vecs[6][13]

					hbw_sd_pfy[x] = hhs_class1[x]*trate_view_vecs[7][1] + hhs_class2[x]*trate_view_vecs[7][2] + hhs_class3[x]*trate_view_vecs[7][3] + hhs_class4[x]*trate_view_vecs[7][4] + hhs_class5[x]*trate_view_vecs[7][5] + hhs_class6[x]*trate_view_vecs[7][6] + hhs_class7[x]*trate_view_vecs[7][7] + hhs_class8[x]*trate_view_vecs[7][8] + hhs_class9[x]*trate_view_vecs[7][9] + hhs_class10[x]*trate_view_vecs[7][10] + hhs_class11[x]*trate_view_vecs[7][11] + hhs_class12[x]*trate_view_vecs[7][12] + hhs_class13[x]*trate_view_vecs[7][13]

					hbw_ld_pfy[x] = hhs_class1[x]*trate_view_vecs[8][1] + hhs_class2[x]*trate_view_vecs[8][2] + hhs_class3[x]*trate_view_vecs[8][3] + hhs_class4[x]*trate_view_vecs[8][4] + hhs_class5[x]*trate_view_vecs[8][5] + hhs_class6[x]*trate_view_vecs[8][6] + hhs_class7[x]*trate_view_vecs[8][7] + hhs_class8[x]*trate_view_vecs[8][8] + hhs_class9[x]*trate_view_vecs[8][9] + hhs_class10[x]*trate_view_vecs[8][10] + hhs_class11[x]*trate_view_vecs[8][11] + hhs_class12[x]*trate_view_vecs[8][12] + hhs_class13[x]*trate_view_vecs[8][13]

					end
				end
			end

		hbw_sd_pfyvec = ArrayToVector(hbw_sd_pfy)
		hbw_ld_pfyvec = ArrayToVector(hbw_ld_pfy)
		hbshop_sd_pfyvec = ArrayToVector(hbshop_sd_pfy)
		hbshop_ld_pfyvec = ArrayToVector(hbshop_ld_pfy)
		hbo_sd_pfyvec = ArrayToVector(hbo_sd_pfy)
		hbo_ld_pfyvec = ArrayToVector(hbo_ld_pfy)

		SetDataVectors(taz_layer_info[11] + "|Internal", {{"[HBW_SD_PFY]", hbw_sd_pfyvec}, {"[HBW_LD_PFY]", hbw_ld_pfyvec}, {"[HBSHOP_SD_PFY]", hbshop_sd_pfyvec}, {"[HBSHOP_LD_PFY]", hbshop_ld_pfyvec}, {"[HBO_SD_PFY]", hbo_sd_pfyvec}, {"[HBO_LD_PFY]", hbo_ld_pfyvec}}, )
		
        //Close everything and void Options
        maps = GetMapNames()
        for i = 1 to maps.length do
            CloseMap(maps[i])
            end

        vws = GetViewNames()
        for i = 1 to vws.length do
            CloseView(vws[i])
            end
            
        Opts = null
		
		end

endMacro