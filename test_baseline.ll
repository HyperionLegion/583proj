; ModuleID = 'test.ll'
source_filename = "test.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

@.str = private unnamed_addr constant [17 x i8] c"Tests completed\0A\00", align 1

; Function Attrs: noinline nounwind uwtable
define dso_local void @small_loop(ptr noundef %0, ptr noundef %1, ptr noundef %2) #0 {
  br label %4

4:                                                ; preds = %11, %3
  %indvars.iv = phi i64 [ 0, %3 ], [ %indvars.iv.next, %11 ]
  %5 = getelementptr inbounds i32, ptr %0, i64 %indvars.iv
  %6 = load i32, ptr %5, align 4
  %7 = getelementptr inbounds i32, ptr %1, i64 %indvars.iv
  %8 = load i32, ptr %7, align 4
  %9 = add nsw i32 %6, %8
  %10 = getelementptr inbounds i32, ptr %2, i64 %indvars.iv
  store i32 %9, ptr %10, align 4
  br label %11

11:                                               ; preds = %4
  %indvars.iv.next = add nuw nsw i64 %indvars.iv, 1
  %exitcond = icmp ne i64 %indvars.iv.next, 8
  br i1 %exitcond, label %4, label %12, !llvm.loop !6

12:                                               ; preds = %11
  ret void
}

; Function Attrs: noinline nounwind uwtable
define dso_local void @large_loop_unit_stride(ptr noundef %0, ptr noundef %1, ptr noundef %2, i32 noundef %3) #0 {
  %5 = ptrtoint ptr %1 to i64
  %6 = ptrtoint ptr %0 to i64
  %7 = ptrtoint ptr %2 to i64
  %8 = icmp slt i32 0, %3
  br i1 %8, label %.lr.ph, label %32

.lr.ph:                                           ; preds = %4
  %wide.trip.count = zext i32 %3 to i64
  %min.iters.check = icmp ult i64 %wide.trip.count, 12
  br i1 %min.iters.check, label %scalar.ph, label %vector.memcheck

vector.memcheck:                                  ; preds = %.lr.ph
  %9 = sub i64 %7, %6
  %diff.check = icmp ult i64 %9, 32
  %10 = sub i64 %7, %5
  %diff.check1 = icmp ult i64 %10, 32
  %conflict.rdx = or i1 %diff.check, %diff.check1
  br i1 %conflict.rdx, label %scalar.ph, label %vector.ph

vector.ph:                                        ; preds = %vector.memcheck
  %n.mod.vf = urem i64 %wide.trip.count, 8
  %n.vec = sub i64 %wide.trip.count, %n.mod.vf
  br label %vector.body

vector.body:                                      ; preds = %vector.body, %vector.ph
  %index = phi i64 [ 0, %vector.ph ], [ %index.next, %vector.body ]
  %11 = add i64 %index, 0
  %12 = getelementptr inbounds i32, ptr %0, i64 %11
  %13 = getelementptr inbounds i32, ptr %12, i32 0
  %14 = getelementptr inbounds i32, ptr %12, i32 4
  %wide.load = load <4 x i32>, ptr %13, align 4
  %wide.load2 = load <4 x i32>, ptr %14, align 4
  %15 = getelementptr inbounds i32, ptr %1, i64 %11
  %16 = getelementptr inbounds i32, ptr %15, i32 0
  %17 = getelementptr inbounds i32, ptr %15, i32 4
  %wide.load3 = load <4 x i32>, ptr %16, align 4
  %wide.load4 = load <4 x i32>, ptr %17, align 4
  %18 = add nsw <4 x i32> %wide.load, %wide.load3
  %19 = add nsw <4 x i32> %wide.load2, %wide.load4
  %20 = getelementptr inbounds i32, ptr %2, i64 %11
  %21 = getelementptr inbounds i32, ptr %20, i32 0
  %22 = getelementptr inbounds i32, ptr %20, i32 4
  store <4 x i32> %18, ptr %21, align 4
  store <4 x i32> %19, ptr %22, align 4
  %index.next = add nuw i64 %index, 8
  %23 = icmp eq i64 %index.next, %n.vec
  br i1 %23, label %middle.block, label %vector.body, !llvm.loop !8

middle.block:                                     ; preds = %vector.body
  %cmp.n = icmp eq i64 %wide.trip.count, %n.vec
  br i1 %cmp.n, label %._crit_edge, label %scalar.ph

scalar.ph:                                        ; preds = %vector.memcheck, %.lr.ph, %middle.block
  %bc.resume.val = phi i64 [ %n.vec, %middle.block ], [ 0, %vector.memcheck ], [ 0, %.lr.ph ]
  br label %24

24:                                               ; preds = %scalar.ph, %31
  %indvars.iv = phi i64 [ %bc.resume.val, %scalar.ph ], [ %indvars.iv.next, %31 ]
  %25 = getelementptr inbounds i32, ptr %0, i64 %indvars.iv
  %26 = load i32, ptr %25, align 4
  %27 = getelementptr inbounds i32, ptr %1, i64 %indvars.iv
  %28 = load i32, ptr %27, align 4
  %29 = add nsw i32 %26, %28
  %30 = getelementptr inbounds i32, ptr %2, i64 %indvars.iv
  store i32 %29, ptr %30, align 4
  br label %31

31:                                               ; preds = %24
  %indvars.iv.next = add nuw nsw i64 %indvars.iv, 1
  %exitcond = icmp ne i64 %indvars.iv.next, %wide.trip.count
  br i1 %exitcond, label %24, label %._crit_edge, !llvm.loop !11

._crit_edge:                                      ; preds = %middle.block, %31
  br label %32

32:                                               ; preds = %._crit_edge, %4
  ret void
}

; Function Attrs: noinline nounwind uwtable
define dso_local void @irregular_stride_loop(ptr noundef %0, ptr noundef %1, i32 noundef %2) #0 {
  %4 = icmp slt i32 0, %2
  br i1 %4, label %.lr.ph, label %24

.lr.ph:                                           ; preds = %3
  %wide.trip.count = zext i32 %2 to i64
  %min.iters.check = icmp ule i64 %wide.trip.count, 12
  br i1 %min.iters.check, label %scalar.ph, label %vector.memcheck

vector.memcheck:                                  ; preds = %.lr.ph
  %5 = shl nuw nsw i64 %wide.trip.count, 2
  %scevgep = getelementptr i8, ptr %1, i64 %5
  %scevgep1 = getelementptr i8, ptr %0, i64 12
  %6 = mul nuw nsw i64 %wide.trip.count, 28
  %7 = add nsw i64 %6, -12
  %scevgep2 = getelementptr i8, ptr %0, i64 %7
  %bound0 = icmp ult ptr %1, %scevgep2
  %bound1 = icmp ult ptr %scevgep1, %scevgep
  %found.conflict = and i1 %bound0, %bound1
  br i1 %found.conflict, label %scalar.ph, label %vector.ph

vector.ph:                                        ; preds = %vector.memcheck
  %n.mod.vf = urem i64 %wide.trip.count, 4
  %8 = icmp eq i64 %n.mod.vf, 0
  %9 = select i1 %8, i64 4, i64 %n.mod.vf
  %n.vec = sub i64 %wide.trip.count, %9
  br label %vector.body

vector.body:                                      ; preds = %vector.body, %vector.ph
  %index = phi i64 [ 0, %vector.ph ], [ %index.next, %vector.body ]
  %10 = add i64 %index, 0
  %11 = mul nuw nsw i64 %10, 7
  %12 = add nuw nsw i64 %11, 3
  %13 = getelementptr inbounds i32, ptr %0, i64 %12
  %wide.vec = load <28 x i32>, ptr %13, align 4
  %strided.vec = shufflevector <28 x i32> %wide.vec, <28 x i32> poison, <4 x i32> <i32 0, i32 7, i32 14, i32 21>
  %14 = getelementptr inbounds i32, ptr %1, i64 %10
  %15 = getelementptr inbounds i32, ptr %14, i32 0
  store <4 x i32> %strided.vec, ptr %15, align 4, !alias.scope !12, !noalias !15
  %index.next = add nuw i64 %index, 4
  %16 = icmp eq i64 %index.next, %n.vec
  br i1 %16, label %middle.block, label %vector.body, !llvm.loop !17

middle.block:                                     ; preds = %vector.body
  br label %scalar.ph

scalar.ph:                                        ; preds = %vector.memcheck, %.lr.ph, %middle.block
  %bc.resume.val = phi i64 [ %n.vec, %middle.block ], [ 0, %vector.memcheck ], [ 0, %.lr.ph ]
  br label %17

17:                                               ; preds = %scalar.ph, %23
  %indvars.iv = phi i64 [ %bc.resume.val, %scalar.ph ], [ %indvars.iv.next, %23 ]
  %18 = mul nuw nsw i64 %indvars.iv, 7
  %19 = add nuw nsw i64 %18, 3
  %20 = getelementptr inbounds i32, ptr %0, i64 %19
  %21 = load i32, ptr %20, align 4
  %22 = getelementptr inbounds i32, ptr %1, i64 %indvars.iv
  store i32 %21, ptr %22, align 4
  br label %23

23:                                               ; preds = %17
  %indvars.iv.next = add nuw nsw i64 %indvars.iv, 1
  %exitcond = icmp ne i64 %indvars.iv.next, %wide.trip.count
  br i1 %exitcond, label %17, label %._crit_edge, !llvm.loop !18

._crit_edge:                                      ; preds = %23
  br label %24

24:                                               ; preds = %._crit_edge, %3
  ret void
}

; Function Attrs: noinline nounwind uwtable
define dso_local void @nested_loops(ptr noundef %0, ptr noundef %1, ptr noundef %2, i32 noundef %3, i32 noundef %4) #0 {
  %6 = icmp slt i32 0, %3
  br i1 %6, label %.lr.ph5, label %25

.lr.ph5:                                          ; preds = %5
  %wide.trip.count11 = zext i32 %3 to i64
  br label %7

7:                                                ; preds = %24, %.lr.ph5
  %indvars.iv8 = phi i64 [ 0, %.lr.ph5 ], [ %indvars.iv.next9, %24 ]
  %8 = icmp slt i32 0, %4
  br i1 %8, label %.lr.ph, label %23

.lr.ph:                                           ; preds = %7
  %wide.trip.count = zext i32 %4 to i64
  br label %9

9:                                                ; preds = %22, %.lr.ph
  %indvars.iv = phi i64 [ 0, %.lr.ph ], [ %indvars.iv.next, %22 ]
  %10 = getelementptr inbounds ptr, ptr %0, i64 %indvars.iv8
  %11 = load ptr, ptr %10, align 8
  %12 = getelementptr inbounds i32, ptr %11, i64 %indvars.iv
  %13 = load i32, ptr %12, align 4
  %14 = getelementptr inbounds ptr, ptr %1, i64 %indvars.iv8
  %15 = load ptr, ptr %14, align 8
  %16 = getelementptr inbounds i32, ptr %15, i64 %indvars.iv
  %17 = load i32, ptr %16, align 4
  %18 = mul nsw i32 %13, %17
  %19 = getelementptr inbounds ptr, ptr %2, i64 %indvars.iv8
  %20 = load ptr, ptr %19, align 8
  %21 = getelementptr inbounds i32, ptr %20, i64 %indvars.iv
  store i32 %18, ptr %21, align 4
  br label %22

22:                                               ; preds = %9
  %indvars.iv.next = add nuw nsw i64 %indvars.iv, 1
  %exitcond = icmp ne i64 %indvars.iv.next, %wide.trip.count
  br i1 %exitcond, label %9, label %._crit_edge, !llvm.loop !19

._crit_edge:                                      ; preds = %22
  br label %23

23:                                               ; preds = %._crit_edge, %7
  br label %24

24:                                               ; preds = %23
  %indvars.iv.next9 = add nuw nsw i64 %indvars.iv8, 1
  %exitcond12 = icmp ne i64 %indvars.iv.next9, %wide.trip.count11
  br i1 %exitcond12, label %7, label %._crit_edge6, !llvm.loop !20

._crit_edge6:                                     ; preds = %24
  br label %25

25:                                               ; preds = %._crit_edge6, %5
  ret void
}

; Function Attrs: noinline nounwind uwtable
define dso_local void @memory_heavy_loop(ptr noundef %0, ptr noundef %1, ptr noundef %2, ptr noundef %3, ptr noundef %4, ptr noundef %5, ptr noundef %6, ptr noundef %7, ptr noundef %8, i32 noundef %9) #0 {
  %11 = ptrtoint ptr %7 to i64
  %12 = ptrtoint ptr %6 to i64
  %13 = ptrtoint ptr %5 to i64
  %14 = ptrtoint ptr %4 to i64
  %15 = ptrtoint ptr %3 to i64
  %16 = ptrtoint ptr %2 to i64
  %17 = ptrtoint ptr %1 to i64
  %18 = ptrtoint ptr %0 to i64
  %19 = ptrtoint ptr %8 to i64
  %20 = icmp slt i32 0, %9
  br i1 %20, label %.lr.ph, label %98

.lr.ph:                                           ; preds = %10
  %wide.trip.count = zext i32 %9 to i64
  %min.iters.check = icmp ult i64 %wide.trip.count, 16
  br i1 %min.iters.check, label %scalar.ph, label %vector.memcheck

vector.memcheck:                                  ; preds = %.lr.ph
  %21 = sub i64 %19, %18
  %diff.check = icmp ult i64 %21, 32
  %22 = sub i64 %19, %17
  %diff.check1 = icmp ult i64 %22, 32
  %conflict.rdx = or i1 %diff.check, %diff.check1
  %23 = sub i64 %19, %16
  %diff.check2 = icmp ult i64 %23, 32
  %conflict.rdx3 = or i1 %conflict.rdx, %diff.check2
  %24 = sub i64 %19, %15
  %diff.check4 = icmp ult i64 %24, 32
  %conflict.rdx5 = or i1 %conflict.rdx3, %diff.check4
  %25 = sub i64 %19, %14
  %diff.check6 = icmp ult i64 %25, 32
  %conflict.rdx7 = or i1 %conflict.rdx5, %diff.check6
  %26 = sub i64 %19, %13
  %diff.check8 = icmp ult i64 %26, 32
  %conflict.rdx9 = or i1 %conflict.rdx7, %diff.check8
  %27 = sub i64 %19, %12
  %diff.check10 = icmp ult i64 %27, 32
  %conflict.rdx11 = or i1 %conflict.rdx9, %diff.check10
  %28 = sub i64 %19, %11
  %diff.check12 = icmp ult i64 %28, 32
  %conflict.rdx13 = or i1 %conflict.rdx11, %diff.check12
  br i1 %conflict.rdx13, label %scalar.ph, label %vector.ph

vector.ph:                                        ; preds = %vector.memcheck
  %n.mod.vf = urem i64 %wide.trip.count, 8
  %n.vec = sub i64 %wide.trip.count, %n.mod.vf
  br label %vector.body

vector.body:                                      ; preds = %vector.body, %vector.ph
  %index = phi i64 [ 0, %vector.ph ], [ %index.next, %vector.body ]
  %29 = add i64 %index, 0
  %30 = getelementptr inbounds i32, ptr %0, i64 %29
  %31 = getelementptr inbounds i32, ptr %30, i32 0
  %32 = getelementptr inbounds i32, ptr %30, i32 4
  %wide.load = load <4 x i32>, ptr %31, align 4
  %wide.load14 = load <4 x i32>, ptr %32, align 4
  %33 = getelementptr inbounds i32, ptr %1, i64 %29
  %34 = getelementptr inbounds i32, ptr %33, i32 0
  %35 = getelementptr inbounds i32, ptr %33, i32 4
  %wide.load15 = load <4 x i32>, ptr %34, align 4
  %wide.load16 = load <4 x i32>, ptr %35, align 4
  %36 = add nsw <4 x i32> %wide.load, %wide.load15
  %37 = add nsw <4 x i32> %wide.load14, %wide.load16
  %38 = getelementptr inbounds i32, ptr %2, i64 %29
  %39 = getelementptr inbounds i32, ptr %38, i32 0
  %40 = getelementptr inbounds i32, ptr %38, i32 4
  %wide.load17 = load <4 x i32>, ptr %39, align 4
  %wide.load18 = load <4 x i32>, ptr %40, align 4
  %41 = add nsw <4 x i32> %36, %wide.load17
  %42 = add nsw <4 x i32> %37, %wide.load18
  %43 = getelementptr inbounds i32, ptr %3, i64 %29
  %44 = getelementptr inbounds i32, ptr %43, i32 0
  %45 = getelementptr inbounds i32, ptr %43, i32 4
  %wide.load19 = load <4 x i32>, ptr %44, align 4
  %wide.load20 = load <4 x i32>, ptr %45, align 4
  %46 = add nsw <4 x i32> %41, %wide.load19
  %47 = add nsw <4 x i32> %42, %wide.load20
  %48 = getelementptr inbounds i32, ptr %4, i64 %29
  %49 = getelementptr inbounds i32, ptr %48, i32 0
  %50 = getelementptr inbounds i32, ptr %48, i32 4
  %wide.load21 = load <4 x i32>, ptr %49, align 4
  %wide.load22 = load <4 x i32>, ptr %50, align 4
  %51 = add nsw <4 x i32> %46, %wide.load21
  %52 = add nsw <4 x i32> %47, %wide.load22
  %53 = getelementptr inbounds i32, ptr %5, i64 %29
  %54 = getelementptr inbounds i32, ptr %53, i32 0
  %55 = getelementptr inbounds i32, ptr %53, i32 4
  %wide.load23 = load <4 x i32>, ptr %54, align 4
  %wide.load24 = load <4 x i32>, ptr %55, align 4
  %56 = add nsw <4 x i32> %51, %wide.load23
  %57 = add nsw <4 x i32> %52, %wide.load24
  %58 = getelementptr inbounds i32, ptr %6, i64 %29
  %59 = getelementptr inbounds i32, ptr %58, i32 0
  %60 = getelementptr inbounds i32, ptr %58, i32 4
  %wide.load25 = load <4 x i32>, ptr %59, align 4
  %wide.load26 = load <4 x i32>, ptr %60, align 4
  %61 = add nsw <4 x i32> %56, %wide.load25
  %62 = add nsw <4 x i32> %57, %wide.load26
  %63 = getelementptr inbounds i32, ptr %7, i64 %29
  %64 = getelementptr inbounds i32, ptr %63, i32 0
  %65 = getelementptr inbounds i32, ptr %63, i32 4
  %wide.load27 = load <4 x i32>, ptr %64, align 4
  %wide.load28 = load <4 x i32>, ptr %65, align 4
  %66 = add nsw <4 x i32> %61, %wide.load27
  %67 = add nsw <4 x i32> %62, %wide.load28
  %68 = getelementptr inbounds i32, ptr %8, i64 %29
  %69 = getelementptr inbounds i32, ptr %68, i32 0
  %70 = getelementptr inbounds i32, ptr %68, i32 4
  store <4 x i32> %66, ptr %69, align 4
  store <4 x i32> %67, ptr %70, align 4
  %index.next = add nuw i64 %index, 8
  %71 = icmp eq i64 %index.next, %n.vec
  br i1 %71, label %middle.block, label %vector.body, !llvm.loop !21

middle.block:                                     ; preds = %vector.body
  %cmp.n = icmp eq i64 %wide.trip.count, %n.vec
  br i1 %cmp.n, label %._crit_edge, label %scalar.ph

scalar.ph:                                        ; preds = %vector.memcheck, %.lr.ph, %middle.block
  %bc.resume.val = phi i64 [ %n.vec, %middle.block ], [ 0, %vector.memcheck ], [ 0, %.lr.ph ]
  br label %72

72:                                               ; preds = %scalar.ph, %97
  %indvars.iv = phi i64 [ %bc.resume.val, %scalar.ph ], [ %indvars.iv.next, %97 ]
  %73 = getelementptr inbounds i32, ptr %0, i64 %indvars.iv
  %74 = load i32, ptr %73, align 4
  %75 = getelementptr inbounds i32, ptr %1, i64 %indvars.iv
  %76 = load i32, ptr %75, align 4
  %77 = add nsw i32 %74, %76
  %78 = getelementptr inbounds i32, ptr %2, i64 %indvars.iv
  %79 = load i32, ptr %78, align 4
  %80 = add nsw i32 %77, %79
  %81 = getelementptr inbounds i32, ptr %3, i64 %indvars.iv
  %82 = load i32, ptr %81, align 4
  %83 = add nsw i32 %80, %82
  %84 = getelementptr inbounds i32, ptr %4, i64 %indvars.iv
  %85 = load i32, ptr %84, align 4
  %86 = add nsw i32 %83, %85
  %87 = getelementptr inbounds i32, ptr %5, i64 %indvars.iv
  %88 = load i32, ptr %87, align 4
  %89 = add nsw i32 %86, %88
  %90 = getelementptr inbounds i32, ptr %6, i64 %indvars.iv
  %91 = load i32, ptr %90, align 4
  %92 = add nsw i32 %89, %91
  %93 = getelementptr inbounds i32, ptr %7, i64 %indvars.iv
  %94 = load i32, ptr %93, align 4
  %95 = add nsw i32 %92, %94
  %96 = getelementptr inbounds i32, ptr %8, i64 %indvars.iv
  store i32 %95, ptr %96, align 4
  br label %97

97:                                               ; preds = %72
  %indvars.iv.next = add nuw nsw i64 %indvars.iv, 1
  %exitcond = icmp ne i64 %indvars.iv.next, %wide.trip.count
  br i1 %exitcond, label %72, label %._crit_edge, !llvm.loop !22

._crit_edge:                                      ; preds = %middle.block, %97
  br label %98

98:                                               ; preds = %._crit_edge, %10
  ret void
}

; Function Attrs: noinline nounwind uwtable
define dso_local void @compute_intensive_loop(ptr noundef %0, ptr noundef %1, i32 noundef %2) #0 {
  %4 = ptrtoint ptr %0 to i64
  %5 = ptrtoint ptr %1 to i64
  %6 = icmp slt i32 0, %2
  br i1 %6, label %.lr.ph, label %39

.lr.ph:                                           ; preds = %3
  %wide.trip.count = zext i32 %2 to i64
  %min.iters.check = icmp ult i64 %wide.trip.count, 8
  br i1 %min.iters.check, label %scalar.ph, label %vector.memcheck

vector.memcheck:                                  ; preds = %.lr.ph
  %7 = sub i64 %5, %4
  %diff.check = icmp ult i64 %7, 32
  br i1 %diff.check, label %scalar.ph, label %vector.ph

vector.ph:                                        ; preds = %vector.memcheck
  %n.mod.vf = urem i64 %wide.trip.count, 8
  %n.vec = sub i64 %wide.trip.count, %n.mod.vf
  br label %vector.body

vector.body:                                      ; preds = %vector.body, %vector.ph
  %index = phi i64 [ 0, %vector.ph ], [ %index.next, %vector.body ]
  %8 = add i64 %index, 0
  %9 = getelementptr inbounds float, ptr %0, i64 %8
  %10 = getelementptr inbounds float, ptr %9, i32 0
  %11 = getelementptr inbounds float, ptr %9, i32 4
  %wide.load = load <4 x float>, ptr %10, align 4
  %wide.load1 = load <4 x float>, ptr %11, align 4
  %12 = fmul <4 x float> %wide.load, %wide.load
  %13 = fmul <4 x float> %wide.load1, %wide.load1
  %14 = call <4 x float> @llvm.fmuladd.v4f32(<4 x float> splat (float 2.000000e+00), <4 x float> %12, <4 x float> %12)
  %15 = call <4 x float> @llvm.fmuladd.v4f32(<4 x float> splat (float 2.000000e+00), <4 x float> %13, <4 x float> %13)
  %16 = fmul <4 x float> splat (float 5.000000e-01), %14
  %17 = fmul <4 x float> splat (float 5.000000e-01), %15
  %18 = fneg <4 x float> %16
  %19 = fneg <4 x float> %17
  %20 = call <4 x float> @llvm.fmuladd.v4f32(<4 x float> %18, <4 x float> %14, <4 x float> %14)
  %21 = call <4 x float> @llvm.fmuladd.v4f32(<4 x float> %19, <4 x float> %15, <4 x float> %15)
  %22 = fadd <4 x float> %20, splat (float 3.000000e+00)
  %23 = fadd <4 x float> %21, splat (float 3.000000e+00)
  %24 = getelementptr inbounds float, ptr %1, i64 %8
  %25 = getelementptr inbounds float, ptr %24, i32 0
  %26 = getelementptr inbounds float, ptr %24, i32 4
  store <4 x float> %22, ptr %25, align 4
  store <4 x float> %23, ptr %26, align 4
  %index.next = add nuw i64 %index, 8
  %27 = icmp eq i64 %index.next, %n.vec
  br i1 %27, label %middle.block, label %vector.body, !llvm.loop !23

middle.block:                                     ; preds = %vector.body
  %cmp.n = icmp eq i64 %wide.trip.count, %n.vec
  br i1 %cmp.n, label %._crit_edge, label %scalar.ph

scalar.ph:                                        ; preds = %vector.memcheck, %.lr.ph, %middle.block
  %bc.resume.val = phi i64 [ %n.vec, %middle.block ], [ 0, %vector.memcheck ], [ 0, %.lr.ph ]
  br label %28

28:                                               ; preds = %scalar.ph, %38
  %indvars.iv = phi i64 [ %bc.resume.val, %scalar.ph ], [ %indvars.iv.next, %38 ]
  %29 = getelementptr inbounds float, ptr %0, i64 %indvars.iv
  %30 = load float, ptr %29, align 4
  %31 = fmul float %30, %30
  %32 = call float @llvm.fmuladd.f32(float 2.000000e+00, float %31, float %31)
  %33 = fmul float 5.000000e-01, %32
  %34 = fneg float %33
  %35 = call float @llvm.fmuladd.f32(float %34, float %32, float %32)
  %36 = fadd float %35, 3.000000e+00
  %37 = getelementptr inbounds float, ptr %1, i64 %indvars.iv
  store float %36, ptr %37, align 4
  br label %38

38:                                               ; preds = %28
  %indvars.iv.next = add nuw nsw i64 %indvars.iv, 1
  %exitcond = icmp ne i64 %indvars.iv.next, %wide.trip.count
  br i1 %exitcond, label %28, label %._crit_edge, !llvm.loop !24

._crit_edge:                                      ; preds = %middle.block, %38
  br label %39

39:                                               ; preds = %._crit_edge, %3
  ret void
}

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare float @llvm.fmuladd.f32(float, float, float) #1

; Function Attrs: noinline nounwind uwtable
define dso_local void @aliasing_loop(ptr noundef %0, ptr noundef %1, i32 noundef %2) #0 {
  %4 = icmp slt i32 0, %2
  br i1 %4, label %.lr.ph, label %24

.lr.ph:                                           ; preds = %3
  %wide.trip.count = zext i32 %2 to i64
  %min.iters.check = icmp ult i64 %wide.trip.count, 8
  br i1 %min.iters.check, label %scalar.ph, label %vector.memcheck

vector.memcheck:                                  ; preds = %.lr.ph
  %5 = shl nuw nsw i64 %wide.trip.count, 2
  %scevgep = getelementptr i8, ptr %0, i64 %5
  %scevgep1 = getelementptr i8, ptr %1, i64 %5
  %bound0 = icmp ult ptr %0, %scevgep1
  %bound1 = icmp ult ptr %1, %scevgep
  %found.conflict = and i1 %bound0, %bound1
  br i1 %found.conflict, label %scalar.ph, label %vector.ph

vector.ph:                                        ; preds = %vector.memcheck
  %n.mod.vf = urem i64 %wide.trip.count, 8
  %n.vec = sub i64 %wide.trip.count, %n.mod.vf
  br label %vector.body

vector.body:                                      ; preds = %vector.body, %vector.ph
  %index = phi i64 [ 0, %vector.ph ], [ %index.next, %vector.body ]
  %6 = add i64 %index, 0
  %7 = getelementptr inbounds i32, ptr %0, i64 %6
  %8 = getelementptr inbounds i32, ptr %7, i32 0
  %9 = getelementptr inbounds i32, ptr %7, i32 4
  %wide.load = load <4 x i32>, ptr %8, align 4, !alias.scope !25, !noalias !28
  %wide.load2 = load <4 x i32>, ptr %9, align 4, !alias.scope !25, !noalias !28
  %10 = getelementptr inbounds i32, ptr %1, i64 %6
  %11 = getelementptr inbounds i32, ptr %10, i32 0
  %12 = getelementptr inbounds i32, ptr %10, i32 4
  %wide.load3 = load <4 x i32>, ptr %11, align 4, !alias.scope !28
  %wide.load4 = load <4 x i32>, ptr %12, align 4, !alias.scope !28
  %13 = add nsw <4 x i32> %wide.load, %wide.load3
  %14 = add nsw <4 x i32> %wide.load2, %wide.load4
  store <4 x i32> %13, ptr %8, align 4, !alias.scope !25, !noalias !28
  store <4 x i32> %14, ptr %9, align 4, !alias.scope !25, !noalias !28
  %index.next = add nuw i64 %index, 8
  %15 = icmp eq i64 %index.next, %n.vec
  br i1 %15, label %middle.block, label %vector.body, !llvm.loop !30

middle.block:                                     ; preds = %vector.body
  %cmp.n = icmp eq i64 %wide.trip.count, %n.vec
  br i1 %cmp.n, label %._crit_edge, label %scalar.ph

scalar.ph:                                        ; preds = %vector.memcheck, %.lr.ph, %middle.block
  %bc.resume.val = phi i64 [ %n.vec, %middle.block ], [ 0, %vector.memcheck ], [ 0, %.lr.ph ]
  br label %16

16:                                               ; preds = %scalar.ph, %23
  %indvars.iv = phi i64 [ %bc.resume.val, %scalar.ph ], [ %indvars.iv.next, %23 ]
  %17 = getelementptr inbounds i32, ptr %0, i64 %indvars.iv
  %18 = load i32, ptr %17, align 4
  %19 = getelementptr inbounds i32, ptr %1, i64 %indvars.iv
  %20 = load i32, ptr %19, align 4
  %21 = add nsw i32 %18, %20
  %22 = getelementptr inbounds i32, ptr %0, i64 %indvars.iv
  store i32 %21, ptr %22, align 4
  br label %23

23:                                               ; preds = %16
  %indvars.iv.next = add nuw nsw i64 %indvars.iv, 1
  %exitcond = icmp ne i64 %indvars.iv.next, %wide.trip.count
  br i1 %exitcond, label %16, label %._crit_edge, !llvm.loop !31

._crit_edge:                                      ; preds = %middle.block, %23
  br label %24

24:                                               ; preds = %._crit_edge, %3
  ret void
}

; Function Attrs: noinline nounwind uwtable
define dso_local void @fixed_large_trip(ptr noundef %0, ptr noundef %1, ptr noundef %2) #0 {
  br i1 false, label %scalar.ph, label %vector.memcheck

vector.memcheck:                                  ; preds = %3
  %scevgep = getelementptr i8, ptr %2, i64 8192
  %scevgep1 = getelementptr i8, ptr %0, i64 8192
  %scevgep2 = getelementptr i8, ptr %1, i64 8192
  %bound0 = icmp ult ptr %2, %scevgep1
  %bound1 = icmp ult ptr %0, %scevgep
  %found.conflict = and i1 %bound0, %bound1
  %bound03 = icmp ult ptr %2, %scevgep2
  %bound14 = icmp ult ptr %1, %scevgep
  %found.conflict5 = and i1 %bound03, %bound14
  %conflict.rdx = or i1 %found.conflict, %found.conflict5
  br i1 %conflict.rdx, label %scalar.ph, label %vector.ph

vector.ph:                                        ; preds = %vector.memcheck
  br label %vector.body

vector.body:                                      ; preds = %vector.body, %vector.ph
  %index = phi i64 [ 0, %vector.ph ], [ %index.next, %vector.body ]
  %4 = add i64 %index, 0
  %5 = getelementptr inbounds double, ptr %0, i64 %4
  %6 = getelementptr inbounds double, ptr %5, i32 0
  %7 = getelementptr inbounds double, ptr %5, i32 2
  %wide.load = load <2 x double>, ptr %6, align 8, !alias.scope !32
  %wide.load6 = load <2 x double>, ptr %7, align 8, !alias.scope !32
  %8 = getelementptr inbounds double, ptr %1, i64 %4
  %9 = getelementptr inbounds double, ptr %8, i32 0
  %10 = getelementptr inbounds double, ptr %8, i32 2
  %wide.load7 = load <2 x double>, ptr %9, align 8, !alias.scope !35
  %wide.load8 = load <2 x double>, ptr %10, align 8, !alias.scope !35
  %wide.load9 = load <2 x double>, ptr %6, align 8, !alias.scope !32
  %wide.load10 = load <2 x double>, ptr %7, align 8, !alias.scope !32
  %11 = call <2 x double> @llvm.fmuladd.v2f64(<2 x double> %wide.load, <2 x double> %wide.load7, <2 x double> %wide.load9)
  %12 = call <2 x double> @llvm.fmuladd.v2f64(<2 x double> %wide.load6, <2 x double> %wide.load8, <2 x double> %wide.load10)
  %13 = getelementptr inbounds double, ptr %2, i64 %4
  %14 = getelementptr inbounds double, ptr %13, i32 0
  %15 = getelementptr inbounds double, ptr %13, i32 2
  store <2 x double> %11, ptr %14, align 8, !alias.scope !37, !noalias !39
  store <2 x double> %12, ptr %15, align 8, !alias.scope !37, !noalias !39
  %index.next = add nuw i64 %index, 4
  %16 = icmp eq i64 %index.next, 1024
  br i1 %16, label %middle.block, label %vector.body, !llvm.loop !40

middle.block:                                     ; preds = %vector.body
  br i1 true, label %27, label %scalar.ph

scalar.ph:                                        ; preds = %vector.memcheck, %3, %middle.block
  %bc.resume.val = phi i64 [ 1024, %middle.block ], [ 0, %vector.memcheck ], [ 0, %3 ]
  br label %17

17:                                               ; preds = %scalar.ph, %26
  %indvars.iv = phi i64 [ %bc.resume.val, %scalar.ph ], [ %indvars.iv.next, %26 ]
  %18 = getelementptr inbounds double, ptr %0, i64 %indvars.iv
  %19 = load double, ptr %18, align 8
  %20 = getelementptr inbounds double, ptr %1, i64 %indvars.iv
  %21 = load double, ptr %20, align 8
  %22 = getelementptr inbounds double, ptr %0, i64 %indvars.iv
  %23 = load double, ptr %22, align 8
  %24 = call double @llvm.fmuladd.f64(double %19, double %21, double %23)
  %25 = getelementptr inbounds double, ptr %2, i64 %indvars.iv
  store double %24, ptr %25, align 8
  br label %26

26:                                               ; preds = %17
  %indvars.iv.next = add nuw nsw i64 %indvars.iv, 1
  %exitcond = icmp ne i64 %indvars.iv.next, 1024
  br i1 %exitcond, label %17, label %27, !llvm.loop !41

27:                                               ; preds = %middle.block, %26
  ret void
}

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare double @llvm.fmuladd.f64(double, double, double) #1

; Function Attrs: noinline nounwind uwtable
define dso_local void @balanced_loop(ptr noundef %0, ptr noundef %1, ptr noundef %2, i32 noundef %3) #0 {
  %5 = icmp slt i32 0, %3
  br i1 %5, label %.lr.ph, label %36

.lr.ph:                                           ; preds = %4
  %wide.trip.count = zext i32 %3 to i64
  %min.iters.check = icmp ult i64 %wide.trip.count, 8
  br i1 %min.iters.check, label %scalar.ph, label %vector.memcheck

vector.memcheck:                                  ; preds = %.lr.ph
  %6 = shl nuw nsw i64 %wide.trip.count, 2
  %scevgep = getelementptr i8, ptr %2, i64 %6
  %scevgep1 = getelementptr i8, ptr %0, i64 %6
  %scevgep2 = getelementptr i8, ptr %1, i64 %6
  %bound0 = icmp ult ptr %2, %scevgep1
  %bound1 = icmp ult ptr %0, %scevgep
  %found.conflict = and i1 %bound0, %bound1
  %bound03 = icmp ult ptr %2, %scevgep2
  %bound14 = icmp ult ptr %1, %scevgep
  %found.conflict5 = and i1 %bound03, %bound14
  %conflict.rdx = or i1 %found.conflict, %found.conflict5
  br i1 %conflict.rdx, label %scalar.ph, label %vector.ph

vector.ph:                                        ; preds = %vector.memcheck
  %n.mod.vf = urem i64 %wide.trip.count, 8
  %n.vec = sub i64 %wide.trip.count, %n.mod.vf
  br label %vector.body

vector.body:                                      ; preds = %vector.body, %vector.ph
  %index = phi i64 [ 0, %vector.ph ], [ %index.next, %vector.body ]
  %7 = add i64 %index, 0
  %8 = getelementptr inbounds float, ptr %0, i64 %7
  %9 = getelementptr inbounds float, ptr %8, i32 0
  %10 = getelementptr inbounds float, ptr %8, i32 4
  %wide.load = load <4 x float>, ptr %9, align 4, !alias.scope !42
  %wide.load6 = load <4 x float>, ptr %10, align 4, !alias.scope !42
  %11 = getelementptr inbounds float, ptr %1, i64 %7
  %12 = getelementptr inbounds float, ptr %11, i32 0
  %13 = getelementptr inbounds float, ptr %11, i32 4
  %wide.load7 = load <4 x float>, ptr %12, align 4, !alias.scope !45
  %wide.load8 = load <4 x float>, ptr %13, align 4, !alias.scope !45
  %14 = fmul <4 x float> %wide.load, %wide.load7
  %15 = fmul <4 x float> %wide.load6, %wide.load8
  %16 = fmul <4 x float> %14, %14
  %17 = fmul <4 x float> %15, %15
  %wide.load9 = load <4 x float>, ptr %9, align 4, !alias.scope !42
  %wide.load10 = load <4 x float>, ptr %10, align 4, !alias.scope !42
  %18 = fadd <4 x float> %16, %wide.load9
  %19 = fadd <4 x float> %17, %wide.load10
  %20 = getelementptr inbounds float, ptr %2, i64 %7
  %21 = getelementptr inbounds float, ptr %20, i32 0
  %22 = getelementptr inbounds float, ptr %20, i32 4
  store <4 x float> %18, ptr %21, align 4, !alias.scope !47, !noalias !49
  store <4 x float> %19, ptr %22, align 4, !alias.scope !47, !noalias !49
  %index.next = add nuw i64 %index, 8
  %23 = icmp eq i64 %index.next, %n.vec
  br i1 %23, label %middle.block, label %vector.body, !llvm.loop !50

middle.block:                                     ; preds = %vector.body
  %cmp.n = icmp eq i64 %wide.trip.count, %n.vec
  br i1 %cmp.n, label %._crit_edge, label %scalar.ph

scalar.ph:                                        ; preds = %vector.memcheck, %.lr.ph, %middle.block
  %bc.resume.val = phi i64 [ %n.vec, %middle.block ], [ 0, %vector.memcheck ], [ 0, %.lr.ph ]
  br label %24

24:                                               ; preds = %scalar.ph, %35
  %indvars.iv = phi i64 [ %bc.resume.val, %scalar.ph ], [ %indvars.iv.next, %35 ]
  %25 = getelementptr inbounds float, ptr %0, i64 %indvars.iv
  %26 = load float, ptr %25, align 4
  %27 = getelementptr inbounds float, ptr %1, i64 %indvars.iv
  %28 = load float, ptr %27, align 4
  %29 = fmul float %26, %28
  %30 = fmul float %29, %29
  %31 = getelementptr inbounds float, ptr %0, i64 %indvars.iv
  %32 = load float, ptr %31, align 4
  %33 = fadd float %30, %32
  %34 = getelementptr inbounds float, ptr %2, i64 %indvars.iv
  store float %33, ptr %34, align 4
  br label %35

35:                                               ; preds = %24
  %indvars.iv.next = add nuw nsw i64 %indvars.iv, 1
  %exitcond = icmp ne i64 %indvars.iv.next, %wide.trip.count
  br i1 %exitcond, label %24, label %._crit_edge, !llvm.loop !51

._crit_edge:                                      ; preds = %middle.block, %35
  br label %36

36:                                               ; preds = %._crit_edge, %4
  ret void
}

; Function Attrs: noinline nounwind uwtable
define dso_local void @tiny_loop(ptr noundef %0) #0 {
  br i1 false, label %scalar.ph, label %vector.ph

vector.ph:                                        ; preds = %1
  br label %vector.body

vector.body:                                      ; preds = %vector.ph
  %2 = getelementptr inbounds i32, ptr %0, i64 0
  %3 = getelementptr inbounds i32, ptr %2, i32 0
  %wide.load = load <4 x i32>, ptr %3, align 4
  %4 = mul nsw <4 x i32> %wide.load, splat (i32 2)
  %5 = getelementptr inbounds i32, ptr %0, i64 0
  %6 = getelementptr inbounds i32, ptr %5, i32 0
  store <4 x i32> %4, ptr %6, align 4
  br label %middle.block

middle.block:                                     ; preds = %vector.body
  br i1 true, label %13, label %scalar.ph

scalar.ph:                                        ; preds = %1, %middle.block
  %bc.resume.val = phi i64 [ 4, %middle.block ], [ 0, %1 ]
  br label %7

7:                                                ; preds = %scalar.ph, %12
  %indvars.iv = phi i64 [ %bc.resume.val, %scalar.ph ], [ %indvars.iv.next, %12 ]
  %8 = getelementptr inbounds i32, ptr %0, i64 %indvars.iv
  %9 = load i32, ptr %8, align 4
  %10 = mul nsw i32 %9, 2
  %11 = getelementptr inbounds i32, ptr %0, i64 %indvars.iv
  store i32 %10, ptr %11, align 4
  br label %12

12:                                               ; preds = %7
  %indvars.iv.next = add nuw nsw i64 %indvars.iv, 1
  %exitcond = icmp ne i64 %indvars.iv.next, 4
  br i1 %exitcond, label %7, label %13, !llvm.loop !52

13:                                               ; preds = %middle.block, %12
  ret void
}

; Function Attrs: noinline nounwind uwtable
define dso_local i32 @main() #0 {
  %1 = sext i32 1000 to i64
  %2 = mul i64 %1, 4
  %3 = call noalias ptr @malloc(i64 noundef %2) #5
  %4 = sext i32 1000 to i64
  %5 = mul i64 %4, 4
  %6 = call noalias ptr @malloc(i64 noundef %5) #5
  %7 = sext i32 1000 to i64
  %8 = mul i64 %7, 4
  %9 = call noalias ptr @malloc(i64 noundef %8) #5
  br i1 false, label %scalar.ph, label %vector.ph

vector.ph:                                        ; preds = %0
  br label %vector.body

vector.body:                                      ; preds = %vector.body, %vector.ph
  %index = phi i64 [ 0, %vector.ph ], [ %index.next, %vector.body ]
  %vec.ind = phi <4 x i64> [ <i64 0, i64 1, i64 2, i64 3>, %vector.ph ], [ %vec.ind.next, %vector.body ]
  %vec.ind1 = phi <4 x i32> [ <i32 0, i32 1, i32 2, i32 3>, %vector.ph ], [ %vec.ind.next2, %vector.body ]
  %step.add = add <4 x i64> %vec.ind, splat (i64 4)
  %step.add3 = add <4 x i32> %vec.ind1, splat (i32 4)
  %10 = add i64 %index, 0
  %11 = getelementptr inbounds i32, ptr %3, i64 %10
  %12 = getelementptr inbounds i32, ptr %11, i32 0
  %13 = getelementptr inbounds i32, ptr %11, i32 4
  store <4 x i32> %vec.ind1, ptr %12, align 4
  store <4 x i32> %step.add3, ptr %13, align 4
  %14 = mul nuw nsw <4 x i64> %vec.ind, splat (i64 2)
  %15 = mul nuw nsw <4 x i64> %step.add, splat (i64 2)
  %16 = getelementptr inbounds i32, ptr %6, i64 %10
  %17 = trunc <4 x i64> %14 to <4 x i32>
  %18 = trunc <4 x i64> %15 to <4 x i32>
  %19 = getelementptr inbounds i32, ptr %16, i32 0
  %20 = getelementptr inbounds i32, ptr %16, i32 4
  store <4 x i32> %17, ptr %19, align 4
  store <4 x i32> %18, ptr %20, align 4
  %index.next = add nuw i64 %index, 8
  %vec.ind.next = add <4 x i64> %step.add, splat (i64 4)
  %vec.ind.next2 = add <4 x i32> %step.add3, splat (i32 4)
  %21 = icmp eq i64 %index.next, 1000
  br i1 %21, label %middle.block, label %vector.body, !llvm.loop !53

middle.block:                                     ; preds = %vector.body
  br i1 true, label %29, label %scalar.ph

scalar.ph:                                        ; preds = %0, %middle.block
  %bc.resume.val = phi i64 [ 1000, %middle.block ], [ 0, %0 ]
  br label %22

22:                                               ; preds = %scalar.ph, %28
  %indvars.iv = phi i64 [ %bc.resume.val, %scalar.ph ], [ %indvars.iv.next, %28 ]
  %23 = getelementptr inbounds i32, ptr %3, i64 %indvars.iv
  %24 = trunc nuw nsw i64 %indvars.iv to i32
  store i32 %24, ptr %23, align 4
  %25 = mul nuw nsw i64 %indvars.iv, 2
  %26 = getelementptr inbounds i32, ptr %6, i64 %indvars.iv
  %27 = trunc nuw nsw i64 %25 to i32
  store i32 %27, ptr %26, align 4
  br label %28

28:                                               ; preds = %22
  %indvars.iv.next = add nuw nsw i64 %indvars.iv, 1
  %exitcond = icmp ne i64 %indvars.iv.next, 1000
  br i1 %exitcond, label %22, label %29, !llvm.loop !54

29:                                               ; preds = %middle.block, %28
  call void @small_loop(ptr noundef %3, ptr noundef %6, ptr noundef %9)
  call void @large_loop_unit_stride(ptr noundef %3, ptr noundef %6, ptr noundef %9, i32 noundef 1000)
  %30 = sext i32 1000 to i64
  %31 = mul i64 %30, 4
  %32 = call noalias ptr @malloc(i64 noundef %31) #5
  %33 = sext i32 1000 to i64
  %34 = mul i64 %33, 4
  %35 = call noalias ptr @malloc(i64 noundef %34) #5
  br i1 false, label %scalar.ph5, label %vector.ph6

vector.ph6:                                       ; preds = %29
  br label %vector.body7

vector.body7:                                     ; preds = %vector.body7, %vector.ph6
  %index8 = phi i64 [ 0, %vector.ph6 ], [ %index.next12, %vector.body7 ]
  %vec.ind9 = phi <4 x i32> [ <i32 0, i32 1, i32 2, i32 3>, %vector.ph6 ], [ %vec.ind.next10, %vector.body7 ]
  %step.add11 = add <4 x i32> %vec.ind9, splat (i32 4)
  %36 = add i64 %index8, 0
  %37 = sitofp <4 x i32> %vec.ind9 to <4 x float>
  %38 = sitofp <4 x i32> %step.add11 to <4 x float>
  %39 = getelementptr inbounds float, ptr %32, i64 %36
  %40 = getelementptr inbounds float, ptr %39, i32 0
  %41 = getelementptr inbounds float, ptr %39, i32 4
  store <4 x float> %37, ptr %40, align 4
  store <4 x float> %38, ptr %41, align 4
  %index.next12 = add nuw i64 %index8, 8
  %vec.ind.next10 = add <4 x i32> %step.add11, splat (i32 4)
  %42 = icmp eq i64 %index.next12, 1000
  br i1 %42, label %middle.block4, label %vector.body7, !llvm.loop !55

middle.block4:                                    ; preds = %vector.body7
  br i1 true, label %48, label %scalar.ph5

scalar.ph5:                                       ; preds = %29, %middle.block4
  %bc.resume.val13 = phi i64 [ 1000, %middle.block4 ], [ 0, %29 ]
  br label %43

43:                                               ; preds = %scalar.ph5, %47
  %indvars.iv5 = phi i64 [ %bc.resume.val13, %scalar.ph5 ], [ %indvars.iv.next6, %47 ]
  %44 = trunc nuw nsw i64 %indvars.iv5 to i32
  %45 = sitofp i32 %44 to float
  %46 = getelementptr inbounds float, ptr %32, i64 %indvars.iv5
  store float %45, ptr %46, align 4
  br label %47

47:                                               ; preds = %43
  %indvars.iv.next6 = add nuw nsw i64 %indvars.iv5, 1
  %exitcond8 = icmp ne i64 %indvars.iv.next6, 1000
  br i1 %exitcond8, label %43, label %48, !llvm.loop !56

48:                                               ; preds = %middle.block4, %47
  call void @compute_intensive_loop(ptr noundef %32, ptr noundef %35, i32 noundef 1000)
  %49 = call i32 (ptr, ...) @printf(ptr noundef @.str)
  call void @free(ptr noundef %3) #6
  call void @free(ptr noundef %6) #6
  call void @free(ptr noundef %9) #6
  call void @free(ptr noundef %32) #6
  call void @free(ptr noundef %35) #6
  ret i32 0
}

; Function Attrs: nounwind allocsize(0)
declare noalias ptr @malloc(i64 noundef) #2

declare i32 @printf(ptr noundef, ...) #3

; Function Attrs: nounwind
declare void @free(ptr noundef) #4

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare <4 x float> @llvm.fmuladd.v4f32(<4 x float>, <4 x float>, <4 x float>) #1

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare <2 x double> @llvm.fmuladd.v2f64(<2 x double>, <2 x double>, <2 x double>) #1

attributes #0 = { noinline nounwind uwtable "frame-pointer"="all" "min-legal-vector-width"="0" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #1 = { nocallback nofree nosync nounwind speculatable willreturn memory(none) }
attributes #2 = { nounwind allocsize(0) "frame-pointer"="all" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #3 = { "frame-pointer"="all" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #4 = { nounwind "frame-pointer"="all" "no-trapping-math"="true" "stack-protector-buffer-size"="8" "target-cpu"="x86-64" "target-features"="+cmov,+cx8,+fxsr,+mmx,+sse,+sse2,+x87" "tune-cpu"="generic" }
attributes #5 = { nounwind allocsize(0) }
attributes #6 = { nounwind }

!llvm.module.flags = !{!0, !1, !2, !3, !4}
!llvm.ident = !{!5}

!0 = !{i32 1, !"wchar_size", i32 4}
!1 = !{i32 8, !"PIC Level", i32 2}
!2 = !{i32 7, !"PIE Level", i32 2}
!3 = !{i32 7, !"uwtable", i32 2}
!4 = !{i32 7, !"frame-pointer", i32 2}
!5 = !{!"clang version 20.1.8 (https://github.com/llvm/llvm-project.git 87f0227cb60147a26a1eeb4fb06e3b505e9c7261)"}
!6 = distinct !{!6, !7}
!7 = !{!"llvm.loop.mustprogress"}
!8 = distinct !{!8, !7, !9, !10}
!9 = !{!"llvm.loop.isvectorized", i32 1}
!10 = !{!"llvm.loop.unroll.runtime.disable"}
!11 = distinct !{!11, !7, !9}
!12 = !{!13}
!13 = distinct !{!13, !14}
!14 = distinct !{!14, !"LVerDomain"}
!15 = !{!16}
!16 = distinct !{!16, !14}
!17 = distinct !{!17, !7, !9, !10}
!18 = distinct !{!18, !7, !9}
!19 = distinct !{!19, !7}
!20 = distinct !{!20, !7}
!21 = distinct !{!21, !7, !9, !10}
!22 = distinct !{!22, !7, !9}
!23 = distinct !{!23, !7, !9, !10}
!24 = distinct !{!24, !7, !9}
!25 = !{!26}
!26 = distinct !{!26, !27}
!27 = distinct !{!27, !"LVerDomain"}
!28 = !{!29}
!29 = distinct !{!29, !27}
!30 = distinct !{!30, !7, !9, !10}
!31 = distinct !{!31, !7, !9}
!32 = !{!33}
!33 = distinct !{!33, !34}
!34 = distinct !{!34, !"LVerDomain"}
!35 = !{!36}
!36 = distinct !{!36, !34}
!37 = !{!38}
!38 = distinct !{!38, !34}
!39 = !{!33, !36}
!40 = distinct !{!40, !7, !9, !10}
!41 = distinct !{!41, !7, !9}
!42 = !{!43}
!43 = distinct !{!43, !44}
!44 = distinct !{!44, !"LVerDomain"}
!45 = !{!46}
!46 = distinct !{!46, !44}
!47 = !{!48}
!48 = distinct !{!48, !44}
!49 = !{!43, !46}
!50 = distinct !{!50, !7, !9, !10}
!51 = distinct !{!51, !7, !9}
!52 = distinct !{!52, !7, !10, !9}
!53 = distinct !{!53, !7, !9, !10}
!54 = distinct !{!54, !7, !10, !9}
!55 = distinct !{!55, !7, !9, !10}
!56 = distinct !{!56, !7, !10, !9}
