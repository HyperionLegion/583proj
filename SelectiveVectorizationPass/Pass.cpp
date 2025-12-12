#include "llvm/IR/PassManager.h"
#include "llvm/Passes/PassBuilder.h"
#include "llvm/Passes/PassPlugin.h"
#include "llvm/Analysis/LoopInfo.h"
#include "llvm/Analysis/ScalarEvolution.h"
#include "llvm/Analysis/ScalarEvolutionExpressions.h"
#include "llvm/Analysis/TargetTransformInfo.h"
#include "llvm/Analysis/AliasAnalysis.h"
#include "llvm/Analysis/LoopAccessAnalysis.h"
#include "llvm/IR/Dominators.h"
#include "llvm/IR/Instructions.h"
#include "llvm/IR/Metadata.h"
#include "llvm/Support/raw_ostream.h"
#include "llvm/Support/Debug.h"
#include "llvm/ADT/Statistic.h"

#include <iostream>
#include <map>
#include <optional>

using namespace llvm;

#define DEBUG_TYPE "selective-vectorization"

// Statistics tracking
STATISTIC(LoopsAnalyzed, "Number of loops analyzed");
STATISTIC(LoopsMarkedForVectorization, "Number of loops marked for vectorization");
STATISTIC(LoopsMarkedAgainstVectorization, "Number of loops marked against vectorization");
STATISTIC(LoopsWithSmallTripCount, "Loops rejected due to small trip count");
STATISTIC(LoopsWithIrregularStride, "Loops rejected due to irregular stride");
STATISTIC(LoopsWithTooManyMemOps, "Loops rejected due to too many memory operations");
STATISTIC(LoopsWithAliasingIssues, "Loops rejected due to potential aliasing");

namespace {

// Heuristic thresholds - these can be tuned
struct VectorizationHeuristics {
  // Minimum trip count to consider vectorization profitable
  static constexpr unsigned MIN_TRIP_COUNT = 32;
  
  // Maximum trip count uncertainty (if we can't determine exact count)
  static constexpr unsigned MAX_TRIP_COUNT_UNCERTAINTY = 1000;
  
  // Maximum number of memory operations per loop iteration
  static constexpr unsigned MAX_MEMORY_OPS_PER_ITER = 6;
  
  // Minimum loop nest depth where vectorization becomes more profitable
  static constexpr unsigned BENEFICIAL_NEST_DEPTH = 2;
  
  // Maximum stride for beneficial vectorization (in elements)
  static constexpr unsigned MAX_BENEFICIAL_STRIDE = 1;
  
  // Score threshold for vectorization decision
  static constexpr int VECTORIZATION_SCORE_THRESHOLD = 10;
};

class SelectiveVectorizationPass : public PassInfoMixin<SelectiveVectorizationPass> {
public:
  PreservedAnalyses run(Function &F, FunctionAnalysisManager &FAM) {
    auto &LI = FAM.getResult<LoopAnalysis>(F);
    auto &SE = FAM.getResult<ScalarEvolutionAnalysis>(F);
    auto &TTI = FAM.getResult<TargetIRAnalysis>(F);
    auto &AA = FAM.getResult<AAManager>(F);
    
    bool Modified = false;
    
    errs() << "=== Analyzing function: " << F.getName() << " ===\n";
    
    // Process all loops in the function
    for (Loop *L : LI) {
      Modified |= processLoop(L, SE, TTI, AA, LI);
    }
    
    return Modified ? PreservedAnalyses::none() : PreservedAnalyses::all();
  }

private:
  bool processLoop(Loop *L, ScalarEvolution &SE, TargetTransformInfo &TTI,
                   AAResults &AA, LoopInfo &LI) {
    bool Modified = false;
    
    // Process inner loops first (post-order traversal)
    for (Loop *SubLoop : L->getSubLoops()) {
      Modified |= processLoop(SubLoop, SE, TTI, AA, LI);
    }
    
    // Only analyze innermost loops for vectorization
    if (!L->isInnermost()) {
      return Modified;
    }
    
    ++LoopsAnalyzed;
    
    errs() << "\n--- Analyzing Loop at depth " << L->getLoopDepth() << " ---\n";
    
    // Calculate vectorization profitability score
    int score = calculateVectorizationScore(L, SE, TTI, AA, LI);
    
    errs() << "Final Score: " << score << " (threshold: " 
           << VectorizationHeuristics::VECTORIZATION_SCORE_THRESHOLD << ")\n";
    
    // Apply decision based on score
    // Only disable unprofitable loops - let LLVM decide for profitable ones
    if (score < VectorizationHeuristics::VECTORIZATION_SCORE_THRESHOLD) {
      Modified |= markLoopForVectorization(L, false);
      ++LoopsMarkedAgainstVectorization;
      errs() << "Decision: DISABLE vectorization\n";
    } else {
      ++LoopsMarkedForVectorization;
      errs() << "Decision: ALLOW vectorization (let LLVM decide)\n";
    }
    
    return Modified;
  }
  
  int calculateVectorizationScore(Loop *L, ScalarEvolution &SE, 
                                   TargetTransformInfo &TTI, AAResults &AA,
                                   LoopInfo &LI) {
    int score = 0;
    
    // Heuristic 1: Trip count analysis
    score += analyzeTripCount(L, SE);
    
    // Heuristic 2: Memory access patterns and stride
    score += analyzeMemoryAccessPattern(L, SE);
    
    // Heuristic 3: Number of memory operations
    score += analyzeMemoryOperationCount(L);
    
    // Heuristic 4: Loop nest depth
    score += analyzeLoopNestDepth(L);
    
    // Heuristic 5: Aliasing potential
    score += analyzeAliasing(L, AA);
    
    // Heuristic 6: Computational intensity
    score += analyzeComputationalIntensity(L);
    
    return score;
  }
  
  int analyzeTripCount(Loop *L, ScalarEvolution &SE) {
    errs() << "  Trip Count Analysis: ";
    
    unsigned TripCount = SE.getSmallConstantTripCount(L);
    
    if (TripCount > 0) {
      errs() << TripCount << " iterations (constant)\n";
      
      if (TripCount < VectorizationHeuristics::MIN_TRIP_COUNT) {
        errs() << "    -> Too small for vectorization\n";
        ++LoopsWithSmallTripCount;
        return -50; // Strong penalty for small trip counts
      } else if (TripCount < 64) {
        return 0; // Neutral for medium trip counts
      } else {
        return 20; // Bonus for large trip counts
      }
    }
    
    // Try to get a backedge taken count estimate
    const SCEV *BECount = SE.getBackedgeTakenCount(L);
    
    // Check if it's a constant
    if (auto *C = dyn_cast<SCEVConstant>(BECount)) {
      uint64_t Count = C->getAPInt().getLimitedValue();
      // Add 1 because backedge-taken count is one less than trip count
      uint64_t ActualTripCount = Count + 1;
      
      errs() << ActualTripCount << " iterations (from backedge count)\n";
      
      if (ActualTripCount < VectorizationHeuristics::MIN_TRIP_COUNT) {
        errs() << "    -> Too small for vectorization\n";
        ++LoopsWithSmallTripCount;
        return -50;
      } else if (ActualTripCount < 64) {
        return 0;
      } else {
        return 20;
      }
    }
    
    // Check if we can at least get a symbolic bound
    if (!isa<SCEVCouldNotCompute>(BECount)) {
      errs() << "symbolic/runtime (computable)\n";
      return 0; // Neutral - probably runtime dependent but analyzable
    }
    
    errs() << "unknown (could not compute)\n";
    return 0; // Neutral for unknown trip count - let other heuristics decide
  }
  
  int analyzeMemoryAccessPattern(Loop *L, ScalarEvolution &SE) {
    errs() << "  Memory Access Pattern: ";
    
    int score = 0;
    bool hasUnitStride = false;
    bool hasIrregularStride = false;
    int memOpsAnalyzed = 0;
    
    for (BasicBlock *BB : L->blocks()) {
      for (Instruction &I : *BB) {
        Value *Ptr = nullptr;
        if (auto *LI = dyn_cast<LoadInst>(&I)) {
          Ptr = LI->getPointerOperand();
        } else if (auto *SI = dyn_cast<StoreInst>(&I)) {
          Ptr = SI->getPointerOperand();
        }
        
        if (Ptr) {
          int strideScore = analyzePointerStride(Ptr, L, SE);
          if (strideScore > 0) hasUnitStride = true;
          if (strideScore < 0) hasIrregularStride = true;
          score += strideScore;
          memOpsAnalyzed++;
        }
      }
    }
    
    if (hasUnitStride && memOpsAnalyzed > 0) {
      errs() << "unit stride detected";
      if (hasIrregularStride) {
        errs() << " (mixed with irregular)";
      }
    } else if (hasIrregularStride) {
      errs() << "irregular strides detected";
      ++LoopsWithIrregularStride;
    } else if (memOpsAnalyzed == 0) {
      errs() << "no memory operations";
    } else {
      errs() << "non-constant stride";
    }
    errs() << "\n";
    
    return score;
  }
  
  int analyzePointerStride(Value *Ptr, Loop *L, ScalarEvolution &SE) {
    const SCEV *PtrSCEV = SE.getSCEV(Ptr);
    const SCEVAddRecExpr *AR = dyn_cast<SCEVAddRecExpr>(PtrSCEV);
    
    if (!AR || AR->getLoop() != L) {
      return 0; // Not analyzable or not loop-variant
    }
    
    const SCEV *StrideSCEV = AR->getStepRecurrence(SE);
    
    if (auto *StrideConst = dyn_cast<SCEVConstant>(StrideSCEV)) {
      int64_t StrideBytes = StrideConst->getAPInt().getSExtValue();
      
      // Determine element size from pointer type
      Type *PtrType = Ptr->getType();
      if (auto *PtrTy = dyn_cast<PointerType>(PtrType)) {
        // In opaque pointer mode, we might not have element type
        // For now, assume common sizes: 1, 4, 8 bytes
        // A stride of 4 bytes for i32* is unit stride
        // A stride of 8 bytes for i64*/double* is unit stride
        
        // Common unit strides in bytes
        if (StrideBytes == 1 || StrideBytes == 4 || StrideBytes == 8) {
          return 10; // Likely unit stride
        } else if (StrideBytes == 2 || StrideBytes == 16) {
          return 10; // Unit stride for i16 or SIMD types
        } else if (std::abs(StrideBytes) <= 32) {
          return 0; // Small stride, neutral
        } else {
          return -15; // Large stride causes gather/scatter
        }
      }
      
      // Fallback: check if stride is small
      if (std::abs(StrideBytes) <= VectorizationHeuristics::MAX_BENEFICIAL_STRIDE) {
        return 10;
      } else if (std::abs(StrideBytes) <= 16) {
        return 0;
      } else {
        return -15;
      }
    }
    
    // Non-constant stride is problematic
    return -20;
  }
  
  int analyzeMemoryOperationCount(Loop *L) {
    errs() << "  Memory Operations: ";
    
    unsigned MemOpCount = 0;
    SmallPtrSet<Value *, 8> SeenBasePointers;
    
    // Only count distinct memory operations (by base pointer)
    // to avoid over-counting from complex addressing modes
    for (BasicBlock *BB : L->blocks()) {
      for (Instruction &I : *BB) {
        Value *Ptr = nullptr;
        if (auto *LI = dyn_cast<LoadInst>(&I)) {
          Ptr = LI->getPointerOperand();
        } else if (auto *SI = dyn_cast<StoreInst>(&I)) {
          Ptr = SI->getPointerOperand();
        }
        
        if (Ptr) {
          // Strip GEPs to get base pointer
          while (auto *GEP = dyn_cast<GetElementPtrInst>(Ptr)) {
            Ptr = GEP->getPointerOperand();
          }
          
          // Only count if we haven't seen this base pointer
          if (SeenBasePointers.insert(Ptr).second) {
            ++MemOpCount;
          }
        }
      }
    }
    
    errs() << MemOpCount << " distinct arrays\n";
    
    if (MemOpCount > VectorizationHeuristics::MAX_MEMORY_OPS_PER_ITER) {
      errs() << "    -> Too many memory operations\n";
      ++LoopsWithTooManyMemOps;
      return -25; // Penalty for memory-bound loops
    } else if (MemOpCount > 0 && MemOpCount <= 4) {
      return 10; // Good balance
    }
    
    return 0;
  }
  
  int analyzeLoopNestDepth(Loop *L) {
    unsigned Depth = L->getLoopDepth();
    errs() << "  Loop Nest Depth: " << Depth << "\n";
    
    // Inner loops in nested structures benefit more from vectorization
    if (Depth >= VectorizationHeuristics::BENEFICIAL_NEST_DEPTH) {
      return 15 + (Depth - VectorizationHeuristics::BENEFICIAL_NEST_DEPTH) * 5;
    }
    
    return 0;
  }
  
  int analyzeAliasing(Loop *L, AAResults &AA) {
    errs() << "  Aliasing Analysis: ";
    
    SmallVector<Instruction *, 16> MemOps;
    
    for (BasicBlock *BB : L->blocks()) {
      for (Instruction &I : *BB) {
        if (isa<LoadInst>(I) || isa<StoreInst>(I)) {
          MemOps.push_back(&I);
        }
      }
    }
    
    unsigned AliasPairs = 0;
    
    for (unsigned i = 0; i < MemOps.size(); ++i) {
      for (unsigned j = i + 1; j < MemOps.size(); ++j) {
        MemoryLocation Loc1 = MemoryLocation::get(MemOps[i]);
        MemoryLocation Loc2 = MemoryLocation::get(MemOps[j]);
        
        if (AA.alias(Loc1, Loc2) == AliasResult::MayAlias) {
          ++AliasPairs;
        }
      }
    }
    
    errs() << AliasPairs << " potential aliasing pairs\n";
    
    if (AliasPairs > 5) {
      errs() << "    -> High aliasing risk\n";
      ++LoopsWithAliasingIssues;
      return -30; // Significant penalty for complex aliasing
    } else if (AliasPairs > 0) {
      return -10; // Small penalty
    }
    
    return 5; // Bonus for no aliasing
  }
  
  int analyzeComputationalIntensity(Loop *L) {
    errs() << "  Computational Intensity: ";
    
    unsigned ArithOps = 0;
    unsigned MemOps = 0;
    
    for (BasicBlock *BB : L->blocks()) {
      for (Instruction &I : *BB) {
        if (I.isBinaryOp() || isa<CmpInst>(I) || isa<SelectInst>(I)) {
          ++ArithOps;
        } else if (isa<LoadInst>(I) || isa<StoreInst>(I)) {
          ++MemOps;
        }
      }
    }
    
    errs() << ArithOps << " arithmetic ops, " << MemOps << " memory ops";
    
    if (MemOps == 0) {
      errs() << " (pure computation)\n";
      return 15;
    }
    
    float Ratio = static_cast<float>(ArithOps) / MemOps;
    errs() << " (ratio: " << Ratio << ")\n";
    
    if (Ratio > 4.0) {
      return 20; // Compute-intensive, good for vectorization
    } else if (Ratio > 2.0) {
      return 10;
    } else if (Ratio < 0.5) {
      return -15; // Memory-bound
    }
    
    return 0;
  }
  
  bool markLoopForVectorization(Loop *L, bool Enable) {
    BasicBlock *Header = L->getHeader();
    if (!Header) {
      errs() << "    [WARNING] No header found, skipping metadata\n";
      return false;
    }
    
    LLVMContext &Context = Header->getContext();
    
    // Create metadata to control vectorization
    MDNode *LoopID = L->getLoopID();
    
    // Create new metadata
    SmallVector<Metadata *, 4> MDs;
    
    // The first operand must be a self-reference (placeholder for now)
    MDs.push_back(nullptr);
    
    // Add vectorization hint
    Metadata *VectorizeEnableMD[] = {
      MDString::get(Context, "llvm.loop.vectorize.enable"),
      ConstantAsMetadata::get(ConstantInt::get(Type::getInt1Ty(Context), Enable ? 1 : 0))
    };
    MDs.push_back(MDNode::get(Context, VectorizeEnableMD));
    
    // Preserve existing metadata if any (except vectorization hints)
    if (LoopID) {
      for (unsigned i = 1; i < LoopID->getNumOperands(); ++i) {
        MDNode *MD = dyn_cast<MDNode>(LoopID->getOperand(i));
        if (MD && MD->getNumOperands() > 0) {
          if (MDString *S = dyn_cast<MDString>(MD->getOperand(0))) {
            // Skip existing vectorization metadata to avoid duplicates
            if (!S->getString().starts_with("llvm.loop.vectorize.")) {
              MDs.push_back(MD);
            }
          }
        }
      }
    }
    
    // Create the new loop ID with self-reference
    MDNode *NewLoopID = MDNode::getDistinct(Context, MDs);
    NewLoopID->replaceOperandWith(0, NewLoopID);
    
    // Set the loop ID
    L->setLoopID(NewLoopID);
    
    // Find all latches (blocks with backedges to header) and set metadata
    SmallVector<BasicBlock *, 4> Latches;
    L->getLoopLatches(Latches);
    
    if (Latches.empty()) {
      errs() << "    [WARNING] No latch blocks found, metadata may not apply\n";
      return true; // Still return true since we set it on the Loop object
    }
    
    // Set metadata on all latch terminators
    for (BasicBlock *Latch : Latches) {
      if (Instruction *TermInst = Latch->getTerminator()) {
        TermInst->setMetadata(LLVMContext::MD_loop, NewLoopID);
      }
    }
    
    return true;
  }
};

} // namespace

extern "C" ::llvm::PassPluginLibraryInfo LLVM_ATTRIBUTE_WEAK
llvmGetPassPluginInfo() {
  return {LLVM_PLUGIN_API_VERSION, "SelectiveVectorizationPass", "v0.1",
          [](PassBuilder &PB) {
            PB.registerPipelineParsingCallback(
                [](StringRef Name, FunctionPassManager &FPM,
                   ArrayRef<PassBuilder::PipelineElement>) {
                  if (Name == "selective-vectorization") {
                    FPM.addPass(SelectiveVectorizationPass());
                    return true;
                  }
                  return false;
                });
          }};
}