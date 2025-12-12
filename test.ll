; ModuleID = 'test_raw.ll'
source_filename = "test.c"
target datalayout = "e-m:e-p270:32:32-p271:32:32-p272:64:64-i64:64-i128:128-f80:128-n8:16:32:64-S128"
target triple = "x86_64-unknown-linux-gnu"

@.str = private unnamed_addr constant [17 x i8] c"Tests completed\0A\00", align 1

; Function Attrs: noinline nounwind uwtable
define dso_local void @small_loop(ptr noundef %0, ptr noundef %1, ptr noundef %2) #0 {
  br label %4

4:                                                ; preds = %3, %11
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
  %5 = icmp slt i32 0, %3
  br i1 %5, label %.lr.ph, label %14

.lr.ph:                                           ; preds = %4
  %wide.trip.count = zext i32 %3 to i64
  br label %6

6:                                                ; preds = %.lr.ph, %13
  %indvars.iv = phi i64 [ 0, %.lr.ph ], [ %indvars.iv.next, %13 ]
  %7 = getelementptr inbounds i32, ptr %0, i64 %indvars.iv
  %8 = load i32, ptr %7, align 4
  %9 = getelementptr inbounds i32, ptr %1, i64 %indvars.iv
  %10 = load i32, ptr %9, align 4
  %11 = add nsw i32 %8, %10
  %12 = getelementptr inbounds i32, ptr %2, i64 %indvars.iv
  store i32 %11, ptr %12, align 4
  br label %13

13:                                               ; preds = %6
  %indvars.iv.next = add nuw nsw i64 %indvars.iv, 1
  %exitcond = icmp ne i64 %indvars.iv.next, %wide.trip.count
  br i1 %exitcond, label %6, label %._crit_edge, !llvm.loop !8

._crit_edge:                                      ; preds = %13
  br label %14

14:                                               ; preds = %._crit_edge, %4
  ret void
}

; Function Attrs: noinline nounwind uwtable
define dso_local void @irregular_stride_loop(ptr noundef %0, ptr noundef %1, i32 noundef %2) #0 {
  %4 = icmp slt i32 0, %2
  br i1 %4, label %.lr.ph, label %12

.lr.ph:                                           ; preds = %3
  %wide.trip.count = zext i32 %2 to i64
  br label %5

5:                                                ; preds = %.lr.ph, %11
  %indvars.iv = phi i64 [ 0, %.lr.ph ], [ %indvars.iv.next, %11 ]
  %6 = mul nuw nsw i64 %indvars.iv, 7
  %7 = add nuw nsw i64 %6, 3
  %8 = getelementptr inbounds i32, ptr %0, i64 %7
  %9 = load i32, ptr %8, align 4
  %10 = getelementptr inbounds i32, ptr %1, i64 %indvars.iv
  store i32 %9, ptr %10, align 4
  br label %11

11:                                               ; preds = %5
  %indvars.iv.next = add nuw nsw i64 %indvars.iv, 1
  %exitcond = icmp ne i64 %indvars.iv.next, %wide.trip.count
  br i1 %exitcond, label %5, label %._crit_edge, !llvm.loop !9

._crit_edge:                                      ; preds = %11
  br label %12

12:                                               ; preds = %._crit_edge, %3
  ret void
}

; Function Attrs: noinline nounwind uwtable
define dso_local void @nested_loops(ptr noundef %0, ptr noundef %1, ptr noundef %2, i32 noundef %3, i32 noundef %4) #0 {
  %6 = icmp slt i32 0, %3
  br i1 %6, label %.lr.ph5, label %25

.lr.ph5:                                          ; preds = %5
  %wide.trip.count11 = zext i32 %3 to i64
  br label %7

7:                                                ; preds = %.lr.ph5, %24
  %indvars.iv8 = phi i64 [ 0, %.lr.ph5 ], [ %indvars.iv.next9, %24 ]
  %8 = icmp slt i32 0, %4
  br i1 %8, label %.lr.ph, label %23

.lr.ph:                                           ; preds = %7
  %wide.trip.count = zext i32 %4 to i64
  br label %9

9:                                                ; preds = %.lr.ph, %22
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
  br i1 %exitcond, label %9, label %._crit_edge, !llvm.loop !10

._crit_edge:                                      ; preds = %22
  br label %23

23:                                               ; preds = %._crit_edge, %7
  br label %24

24:                                               ; preds = %23
  %indvars.iv.next9 = add nuw nsw i64 %indvars.iv8, 1
  %exitcond12 = icmp ne i64 %indvars.iv.next9, %wide.trip.count11
  br i1 %exitcond12, label %7, label %._crit_edge6, !llvm.loop !11

._crit_edge6:                                     ; preds = %24
  br label %25

25:                                               ; preds = %._crit_edge6, %5
  ret void
}

; Function Attrs: noinline nounwind uwtable
define dso_local void @memory_heavy_loop(ptr noundef %0, ptr noundef %1, ptr noundef %2, ptr noundef %3, ptr noundef %4, ptr noundef %5, ptr noundef %6, ptr noundef %7, ptr noundef %8, i32 noundef %9) #0 {
  %11 = icmp slt i32 0, %9
  br i1 %11, label %.lr.ph, label %38

.lr.ph:                                           ; preds = %10
  %wide.trip.count = zext i32 %9 to i64
  br label %12

12:                                               ; preds = %.lr.ph, %37
  %indvars.iv = phi i64 [ 0, %.lr.ph ], [ %indvars.iv.next, %37 ]
  %13 = getelementptr inbounds i32, ptr %0, i64 %indvars.iv
  %14 = load i32, ptr %13, align 4
  %15 = getelementptr inbounds i32, ptr %1, i64 %indvars.iv
  %16 = load i32, ptr %15, align 4
  %17 = add nsw i32 %14, %16
  %18 = getelementptr inbounds i32, ptr %2, i64 %indvars.iv
  %19 = load i32, ptr %18, align 4
  %20 = add nsw i32 %17, %19
  %21 = getelementptr inbounds i32, ptr %3, i64 %indvars.iv
  %22 = load i32, ptr %21, align 4
  %23 = add nsw i32 %20, %22
  %24 = getelementptr inbounds i32, ptr %4, i64 %indvars.iv
  %25 = load i32, ptr %24, align 4
  %26 = add nsw i32 %23, %25
  %27 = getelementptr inbounds i32, ptr %5, i64 %indvars.iv
  %28 = load i32, ptr %27, align 4
  %29 = add nsw i32 %26, %28
  %30 = getelementptr inbounds i32, ptr %6, i64 %indvars.iv
  %31 = load i32, ptr %30, align 4
  %32 = add nsw i32 %29, %31
  %33 = getelementptr inbounds i32, ptr %7, i64 %indvars.iv
  %34 = load i32, ptr %33, align 4
  %35 = add nsw i32 %32, %34
  %36 = getelementptr inbounds i32, ptr %8, i64 %indvars.iv
  store i32 %35, ptr %36, align 4
  br label %37

37:                                               ; preds = %12
  %indvars.iv.next = add nuw nsw i64 %indvars.iv, 1
  %exitcond = icmp ne i64 %indvars.iv.next, %wide.trip.count
  br i1 %exitcond, label %12, label %._crit_edge, !llvm.loop !12

._crit_edge:                                      ; preds = %37
  br label %38

38:                                               ; preds = %._crit_edge, %10
  ret void
}

; Function Attrs: noinline nounwind uwtable
define dso_local void @compute_intensive_loop(ptr noundef %0, ptr noundef %1, i32 noundef %2) #0 {
  %4 = icmp slt i32 0, %2
  br i1 %4, label %.lr.ph, label %16

.lr.ph:                                           ; preds = %3
  %wide.trip.count = zext i32 %2 to i64
  br label %5

5:                                                ; preds = %.lr.ph, %15
  %indvars.iv = phi i64 [ 0, %.lr.ph ], [ %indvars.iv.next, %15 ]
  %6 = getelementptr inbounds float, ptr %0, i64 %indvars.iv
  %7 = load float, ptr %6, align 4
  %8 = fmul float %7, %7
  %9 = call float @llvm.fmuladd.f32(float 2.000000e+00, float %8, float %8)
  %10 = fmul float 5.000000e-01, %9
  %11 = fneg float %10
  %12 = call float @llvm.fmuladd.f32(float %11, float %9, float %9)
  %13 = fadd float %12, 3.000000e+00
  %14 = getelementptr inbounds float, ptr %1, i64 %indvars.iv
  store float %13, ptr %14, align 4
  br label %15

15:                                               ; preds = %5
  %indvars.iv.next = add nuw nsw i64 %indvars.iv, 1
  %exitcond = icmp ne i64 %indvars.iv.next, %wide.trip.count
  br i1 %exitcond, label %5, label %._crit_edge, !llvm.loop !13

._crit_edge:                                      ; preds = %15
  br label %16

16:                                               ; preds = %._crit_edge, %3
  ret void
}

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare float @llvm.fmuladd.f32(float, float, float) #1

; Function Attrs: noinline nounwind uwtable
define dso_local void @aliasing_loop(ptr noundef %0, ptr noundef %1, i32 noundef %2) #0 {
  %4 = icmp slt i32 0, %2
  br i1 %4, label %.lr.ph, label %13

.lr.ph:                                           ; preds = %3
  %wide.trip.count = zext i32 %2 to i64
  br label %5

5:                                                ; preds = %.lr.ph, %12
  %indvars.iv = phi i64 [ 0, %.lr.ph ], [ %indvars.iv.next, %12 ]
  %6 = getelementptr inbounds i32, ptr %0, i64 %indvars.iv
  %7 = load i32, ptr %6, align 4
  %8 = getelementptr inbounds i32, ptr %1, i64 %indvars.iv
  %9 = load i32, ptr %8, align 4
  %10 = add nsw i32 %7, %9
  %11 = getelementptr inbounds i32, ptr %0, i64 %indvars.iv
  store i32 %10, ptr %11, align 4
  br label %12

12:                                               ; preds = %5
  %indvars.iv.next = add nuw nsw i64 %indvars.iv, 1
  %exitcond = icmp ne i64 %indvars.iv.next, %wide.trip.count
  br i1 %exitcond, label %5, label %._crit_edge, !llvm.loop !14

._crit_edge:                                      ; preds = %12
  br label %13

13:                                               ; preds = %._crit_edge, %3
  ret void
}

; Function Attrs: noinline nounwind uwtable
define dso_local void @fixed_large_trip(ptr noundef %0, ptr noundef %1, ptr noundef %2) #0 {
  br label %4

4:                                                ; preds = %3, %13
  %indvars.iv = phi i64 [ 0, %3 ], [ %indvars.iv.next, %13 ]
  %5 = getelementptr inbounds double, ptr %0, i64 %indvars.iv
  %6 = load double, ptr %5, align 8
  %7 = getelementptr inbounds double, ptr %1, i64 %indvars.iv
  %8 = load double, ptr %7, align 8
  %9 = getelementptr inbounds double, ptr %0, i64 %indvars.iv
  %10 = load double, ptr %9, align 8
  %11 = call double @llvm.fmuladd.f64(double %6, double %8, double %10)
  %12 = getelementptr inbounds double, ptr %2, i64 %indvars.iv
  store double %11, ptr %12, align 8
  br label %13

13:                                               ; preds = %4
  %indvars.iv.next = add nuw nsw i64 %indvars.iv, 1
  %exitcond = icmp ne i64 %indvars.iv.next, 1024
  br i1 %exitcond, label %4, label %14, !llvm.loop !15

14:                                               ; preds = %13
  ret void
}

; Function Attrs: nocallback nofree nosync nounwind speculatable willreturn memory(none)
declare double @llvm.fmuladd.f64(double, double, double) #1

; Function Attrs: noinline nounwind uwtable
define dso_local void @balanced_loop(ptr noundef %0, ptr noundef %1, ptr noundef %2, i32 noundef %3) #0 {
  %5 = icmp slt i32 0, %3
  br i1 %5, label %.lr.ph, label %18

.lr.ph:                                           ; preds = %4
  %wide.trip.count = zext i32 %3 to i64
  br label %6

6:                                                ; preds = %.lr.ph, %17
  %indvars.iv = phi i64 [ 0, %.lr.ph ], [ %indvars.iv.next, %17 ]
  %7 = getelementptr inbounds float, ptr %0, i64 %indvars.iv
  %8 = load float, ptr %7, align 4
  %9 = getelementptr inbounds float, ptr %1, i64 %indvars.iv
  %10 = load float, ptr %9, align 4
  %11 = fmul float %8, %10
  %12 = fmul float %11, %11
  %13 = getelementptr inbounds float, ptr %0, i64 %indvars.iv
  %14 = load float, ptr %13, align 4
  %15 = fadd float %12, %14
  %16 = getelementptr inbounds float, ptr %2, i64 %indvars.iv
  store float %15, ptr %16, align 4
  br label %17

17:                                               ; preds = %6
  %indvars.iv.next = add nuw nsw i64 %indvars.iv, 1
  %exitcond = icmp ne i64 %indvars.iv.next, %wide.trip.count
  br i1 %exitcond, label %6, label %._crit_edge, !llvm.loop !16

._crit_edge:                                      ; preds = %17
  br label %18

18:                                               ; preds = %._crit_edge, %4
  ret void
}

; Function Attrs: noinline nounwind uwtable
define dso_local void @tiny_loop(ptr noundef %0) #0 {
  br label %2

2:                                                ; preds = %1, %7
  %indvars.iv = phi i64 [ 0, %1 ], [ %indvars.iv.next, %7 ]
  %3 = getelementptr inbounds i32, ptr %0, i64 %indvars.iv
  %4 = load i32, ptr %3, align 4
  %5 = mul nsw i32 %4, 2
  %6 = getelementptr inbounds i32, ptr %0, i64 %indvars.iv
  store i32 %5, ptr %6, align 4
  br label %7

7:                                                ; preds = %2
  %indvars.iv.next = add nuw nsw i64 %indvars.iv, 1
  %exitcond = icmp ne i64 %indvars.iv.next, 4
  br i1 %exitcond, label %2, label %8, !llvm.loop !17

8:                                                ; preds = %7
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
  br label %10

10:                                               ; preds = %0, %16
  %indvars.iv = phi i64 [ 0, %0 ], [ %indvars.iv.next, %16 ]
  %11 = getelementptr inbounds i32, ptr %3, i64 %indvars.iv
  %12 = trunc nuw nsw i64 %indvars.iv to i32
  store i32 %12, ptr %11, align 4
  %13 = mul nuw nsw i64 %indvars.iv, 2
  %14 = getelementptr inbounds i32, ptr %6, i64 %indvars.iv
  %15 = trunc nuw nsw i64 %13 to i32
  store i32 %15, ptr %14, align 4
  br label %16

16:                                               ; preds = %10
  %indvars.iv.next = add nuw nsw i64 %indvars.iv, 1
  %exitcond = icmp ne i64 %indvars.iv.next, 1000
  br i1 %exitcond, label %10, label %17, !llvm.loop !18

17:                                               ; preds = %16
  call void @small_loop(ptr noundef %3, ptr noundef %6, ptr noundef %9)
  call void @large_loop_unit_stride(ptr noundef %3, ptr noundef %6, ptr noundef %9, i32 noundef 1000)
  %18 = sext i32 1000 to i64
  %19 = mul i64 %18, 4
  %20 = call noalias ptr @malloc(i64 noundef %19) #5
  %21 = sext i32 1000 to i64
  %22 = mul i64 %21, 4
  %23 = call noalias ptr @malloc(i64 noundef %22) #5
  br label %24

24:                                               ; preds = %17, %28
  %indvars.iv5 = phi i64 [ 0, %17 ], [ %indvars.iv.next6, %28 ]
  %25 = trunc nuw nsw i64 %indvars.iv5 to i32
  %26 = sitofp i32 %25 to float
  %27 = getelementptr inbounds float, ptr %20, i64 %indvars.iv5
  store float %26, ptr %27, align 4
  br label %28

28:                                               ; preds = %24
  %indvars.iv.next6 = add nuw nsw i64 %indvars.iv5, 1
  %exitcond8 = icmp ne i64 %indvars.iv.next6, 1000
  br i1 %exitcond8, label %24, label %29, !llvm.loop !19

29:                                               ; preds = %28
  call void @compute_intensive_loop(ptr noundef %20, ptr noundef %23, i32 noundef 1000)
  %30 = call i32 (ptr, ...) @printf(ptr noundef @.str)
  call void @free(ptr noundef %3) #6
  call void @free(ptr noundef %6) #6
  call void @free(ptr noundef %9) #6
  call void @free(ptr noundef %20) #6
  call void @free(ptr noundef %23) #6
  ret i32 0
}

; Function Attrs: nounwind allocsize(0)
declare noalias ptr @malloc(i64 noundef) #2

declare i32 @printf(ptr noundef, ...) #3

; Function Attrs: nounwind
declare void @free(ptr noundef) #4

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
!8 = distinct !{!8, !7}
!9 = distinct !{!9, !7}
!10 = distinct !{!10, !7}
!11 = distinct !{!11, !7}
!12 = distinct !{!12, !7}
!13 = distinct !{!13, !7}
!14 = distinct !{!14, !7}
!15 = distinct !{!15, !7}
!16 = distinct !{!16, !7}
!17 = distinct !{!17, !7}
!18 = distinct !{!18, !7}
!19 = distinct !{!19, !7}
